using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using Pulgapp.Server.App.Localization;
using Pulgapp.Server.App.Network;
using Pulgapp.Server.App.Settings;
using Pulgapp.Server.App.Startup;
using Pulgapp.Server.App.Tray;
using Pulgapp.Server.Core;
using Pulgapp.Server.Infrastructure;
using Pulgapp.Server.Protocol;
using QRCoder;
using Brush = System.Windows.Media.Brush;
using Button = System.Windows.Controls.Button;
using Color = System.Windows.Media.Color;
using MessageBox = System.Windows.MessageBox;

namespace Pulgapp.Server.App;

public partial class MainWindow : Window
{
    private const string ViGEmBusReleaseUrl = "https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0";
    private const string NetworkSettingsUri = "ms-settings:network-status";
    private const int DefaultTcpPort = 26760;
    private const int DefaultUdpPort = 26761;
    private const int DwmwaUseImmersiveDarkMode = 20;
    private const int DwmwaUseImmersiveDarkModeBefore20H1 = 19;
    private const int WmGetMinMaxInfo = 0x0024;
    private const uint MonitorDefaultToNearest = 0x00000002;

    // Frozen brushes — zero allocations inside the 30 FPS dashboard loop.
    private static readonly SolidColorBrush OnlineBadgeBg = CreateFrozenBrush(0x12, 0x22, 0x1A);
    private static readonly SolidColorBrush OnlineBadgeBorder = CreateFrozenBrush(0x34, 0xC7, 0x7B);
    private static readonly SolidColorBrush OnlineTextBrush = CreateFrozenBrush(0x34, 0xC7, 0x7B);
    private static readonly SolidColorBrush OfflineBadgeBg = CreateFrozenBrush(0x0C, 0x0C, 0x0B);
    private static readonly SolidColorBrush OfflineBadgeBorder = CreateFrozenBrush(0x31, 0x2E, 0x29);
    private static readonly SolidColorBrush OfflineDotBrush = CreateFrozenBrush(0x6F, 0x6A, 0x61);
    private static readonly SolidColorBrush OfflineTextBrush = CreateFrozenBrush(0xA6, 0xA0, 0x95);

    private static readonly SolidColorBrush LedGreenBrush = CreateFrozenBrush(0x34, 0xC7, 0x7B);
    private static readonly SolidColorBrush LedBlueBrush = CreateFrozenBrush(0x3B, 0x82, 0xF6);
    private static readonly SolidColorBrush LedRedBrush = CreateFrozenBrush(0xE5, 0x48, 0x4D);
    private static readonly SolidColorBrush LedYellowBrush = CreateFrozenBrush(0xEA, 0xB3, 0x08);
    private static readonly SolidColorBrush LedMutedBrush = CreateFrozenBrush(0x6F, 0x6A, 0x61);

    private static readonly Geometry MaximizeIconGeometry = Geometry.Parse("M 0.5 0.5 L 9.5 0.5 L 9.5 9.5 L 0.5 9.5 Z");
    private static readonly Geometry RestoreIconGeometry = Geometry.Parse("M 2.5 0.5 L 9.5 0.5 L 9.5 7.5 M 0.5 2.5 L 7.5 2.5 L 7.5 9.5 L 0.5 9.5 Z");

    private readonly DispatcherTimer _refreshTimer;
    private readonly AppSettings _settings;
    private readonly SystemTrayManager _trayManager;
    private readonly INetworkProfileDetector _networkProfileDetector;
    private readonly SlotDashboardRow[] _slotRows = Enumerable.Range(1, 8).Select(slot => new SlotDashboardRow(slot)).ToArray();

    private bool _isInitializing = true;
    private bool _isRefreshing;
    private bool _hasActiveLanIp;
    private int _currentTcpPort = DefaultTcpPort;
    private PulgappServer? _server;
    private X360VirtualControllerFactory? _controllerFactory;
    private DriverHealthState _driverHealth = DriverHealthState.Checking;
    private NetworkProfileKind _networkProfile = NetworkProfileKind.Unknown;
    private bool _isClosing;
    private bool _isExplicitExit;
    private string? _lastQrPin;
    private string? _lastQrIp;
    private string? _lastGeneratedUri;

    static MainWindow()
    {
        MaximizeIconGeometry.Freeze();
        RestoreIconGeometry.Freeze();
    }

    public MainWindow(bool startMinimized = false)
        : this(SettingsManager.Load(), startMinimized)
    {
    }

    public MainWindow(AppSettings settings, bool startMinimized = false)
    {
        _settings = settings ?? throw new ArgumentNullException(nameof(settings));
        _networkProfileDetector = new WindowsNetworkProfileDetector();

        InitializeComponent();

        StartWithWindowsCheckBox.IsChecked = _settings.StartWithWindows;
        MinimizeToTrayCheckBox.IsChecked = _settings.MinimizeToTrayOnClose;
        AutoStartServerCheckBox.IsChecked = _settings.AutoStartServer;
        SyncLanguageRadioButtons(LocalizationService.CurrentSetting);

        _trayManager = new SystemTrayManager(
            onOpenRequested: () => Dispatcher.Invoke(RestoreFromTray),
            onExitRequested: () => Dispatcher.Invoke(ExitApplication));

        LocalizationService.LanguageChanged += OnLanguageChanged;

        XboxSlotsControl.ItemsSource = _slotRows.Where(slot => slot.IsXbox).ToArray();
        Ds4SlotsControl.ItemsSource = _slotRows.Where(slot => !slot.IsXbox).ToArray();

        RefreshNetworkAndAddresses();
        ApplyLocalizedStaticLabels();

        _isInitializing = false;

        _refreshTimer = new DispatcherTimer(TimeSpan.FromMilliseconds(33), DispatcherPriority.Normal, RefreshDashboard, Dispatcher);
        _refreshTimer.Start();

        _ = CheckDriverHealthAsync();

        if (startMinimized)
        {
            WindowState = WindowState.Minimized;
            Hide();
        }

        if (_settings.AutoStartServer || startMinimized)
        {
            _ = StartServerCoreAsync(showModalOnError: false);
        }
        else
        {
            RefreshDashboard(this, EventArgs.Empty);
        }
    }

    protected override void OnSourceInitialized(EventArgs e)
    {
        base.OnSourceInitialized(e);

        var hwnd = new WindowInteropHelper(this).Handle;
        if (hwnd == IntPtr.Zero)
        {
            return;
        }

        ApplyImmersiveDarkMode(hwnd);
        var source = HwndSource.FromHwnd(hwnd);
        source?.AddHook(WindowProc);
    }

    public void RestoreFromTray()
    {
        Show();
        if (WindowState == WindowState.Minimized)
        {
            WindowState = WindowState.Normal;
        }

        Activate();
        Focus();
    }

    private void ExitApplication()
    {
        _isExplicitExit = true;
        Close();
    }

    private void OnLanguageChanged(string language)
    {
        Dispatcher.Invoke(() =>
        {
            var prevInit = _isInitializing;
            _isInitializing = true;
            try
            {
                SyncLanguageRadioButtons(LocalizationService.CurrentSetting);
            }
            finally
            {
                _isInitializing = prevInit;
            }

            ApplyLocalizedStaticLabels();
            _trayManager.RefreshLocalizedText();
            foreach (var row in _slotRows)
            {
                row.NotifyLocalizationChanged();
            }

            if (!_hasActiveLanIp)
            {
                RefreshNetworkAndAddresses();
            }

            _ = RefreshDashboardAsync();
        });
    }

    private void SyncLanguageRadioButtons(string normalizedSetting)
    {
        LangAutoRadio.IsChecked = normalizedSetting == LocalizationService.Auto;
        LangEsRadio.IsChecked = normalizedSetting == LocalizationService.Spanish;
        LangEnRadio.IsChecked = normalizedSetting == LocalizationService.English;
    }

    private void ApplyLocalizedStaticLabels()
    {
        Title = LocalizationService.GetString("Str_AppTitle", "PadLink Server");
        UpdateMaximizeRestoreVisuals();
        UpdateDriverHealthVisuals();
        UpdateNetworkProfileVisuals();
    }

    private void LanguageRadio_Checked(object sender, RoutedEventArgs e)
    {
        if (_isInitializing || sender is not System.Windows.Controls.RadioButton { Tag: string languageSetting })
        {
            return;
        }

        var normalized = LocalizationService.NormalizeLanguageSetting(languageSetting);
        if (string.Equals(_settings.Language, normalized, StringComparison.OrdinalIgnoreCase))
        {
            return;
        }

        _settings.Language = normalized;
        SettingsManager.Save(_settings);
        LocalizationService.ApplyLanguage(normalized);
    }

    private async Task CheckDriverHealthAsync()
    {
        if (_server is not null)
        {
            _driverHealth = DriverHealthState.Available;
            UpdateDriverHealthVisuals();
            return;
        }

        _driverHealth = DriverHealthState.Checking;
        UpdateDriverHealthVisuals();

        var available = await Task.Run(() =>
        {
            try
            {
                using var probe = new X360VirtualControllerFactory();
                return true;
            }
            catch
            {
                return false;
            }
        });

        if (_server is not null)
        {
            _driverHealth = DriverHealthState.Available;
        }
        else
        {
            _driverHealth = available ? DriverHealthState.Available : DriverHealthState.Unavailable;
        }

        UpdateDriverHealthVisuals();
    }

    private void UpdateDriverHealthVisuals()
    {
        switch (_driverHealth)
        {
            case DriverHealthState.Available:
                DriverLedDot.Fill = LedGreenBrush;
                DriverStatusText.Text = LocalizationService.GetString("Str_DriverAvailable", "Healthy");
                DriverStatusText.Foreground = LedGreenBrush;
                DriverWarningBanner.Visibility = Visibility.Collapsed;
                break;

            case DriverHealthState.Unavailable:
                DriverLedDot.Fill = LedRedBrush;
                DriverStatusText.Text = LocalizationService.GetString("Str_DriverUnavailable", "Missing / Error");
                DriverStatusText.Foreground = LedRedBrush;
                DriverWarningBanner.Visibility = Visibility.Visible;
                break;

            default:
                DriverLedDot.Fill = LedYellowBrush;
                DriverStatusText.Text = LocalizationService.GetString("Str_DriverChecking", "Checking...");
                DriverStatusText.Foreground = LedYellowBrush;
                DriverWarningBanner.Visibility = Visibility.Collapsed;
                break;
        }
    }

    private void RefreshNetworkAndAddresses()
    {
        var previousSelection = _hasActiveLanIp ? IpSelectorComboBox.SelectedItem as string : null;
        var ips = GetCandidateIpv4Addresses();
        _hasActiveLanIp = ips.Count > 0;

        if (_hasActiveLanIp)
        {
            AddressesText.Text = string.Join("  •  ", ips);
            IpSelectorComboBox.IsEnabled = true;
            IpSelectorComboBox.ItemsSource = ips;
            var matchedIndex = previousSelection is null ? 0 : ips.IndexOf(previousSelection);
            IpSelectorComboBox.SelectedIndex = matchedIndex >= 0 ? matchedIndex : 0;
        }
        else
        {
            var noActiveText = LocalizationService.GetString("Str_IpNoActive", "No active LAN IPv4 interface found.");
            AddressesText.Text = noActiveText;
            IpSelectorComboBox.IsEnabled = false;
            IpSelectorComboBox.ItemsSource = new[] { noActiveText };
            IpSelectorComboBox.SelectedIndex = 0;
        }

        _networkProfile = _networkProfileDetector.DetectActiveProfile();
        UpdateNetworkProfileVisuals();
        _lastQrIp = null;
    }

    private void UpdateNetworkProfileVisuals()
    {
        switch (_networkProfile)
        {
            case NetworkProfileKind.Private:
                NetProfileLedDot.Fill = LedGreenBrush;
                NetProfileStatusText.Text = LocalizationService.GetString("Str_NetProfilePrivate", "Private");
                NetProfileStatusText.Foreground = LedGreenBrush;
                PublicNetworkBanner.Visibility = Visibility.Collapsed;
                break;

            case NetworkProfileKind.Domain:
                NetProfileLedDot.Fill = LedBlueBrush;
                NetProfileStatusText.Text = LocalizationService.GetString("Str_NetProfileDomain", "Domain");
                NetProfileStatusText.Foreground = LedBlueBrush;
                PublicNetworkBanner.Visibility = Visibility.Collapsed;
                break;

            case NetworkProfileKind.Public:
                NetProfileLedDot.Fill = LedRedBrush;
                NetProfileStatusText.Text = LocalizationService.GetString("Str_NetProfilePublic", "Public");
                NetProfileStatusText.Foreground = LedRedBrush;
                PublicNetworkBanner.Visibility = Visibility.Visible;
                break;

            default:
                NetProfileLedDot.Fill = LedMutedBrush;
                NetProfileStatusText.Text = LocalizationService.GetString("Str_NetProfileUnknown", "Unknown");
                NetProfileStatusText.Foreground = OfflineTextBrush;
                PublicNetworkBanner.Visibility = Visibility.Collapsed;
                break;
        }
    }

    private async void StartButton_Click(object sender, RoutedEventArgs e)
    {
        await StartServerCoreAsync(showModalOnError: true);
    }

    private async Task StartServerCoreAsync(bool showModalOnError)
    {
        if (_server is not null)
        {
            return;
        }

        try
        {
            _controllerFactory = new X360VirtualControllerFactory();
            _driverHealth = DriverHealthState.Available;
            var coordinator = new SessionCoordinator(_controllerFactory, TimeProvider.System);
            _server = new PulgappServer(new PulgappServerOptions(ServerName: "PadLink Server"), coordinator);
            await _server.StartAsync();
        }
        catch (Exception exception)
        {
            _server = null;
            _controllerFactory?.Dispose();
            _controllerFactory = null;
            _driverHealth = DriverHealthState.Unavailable;
            if (showModalOnError && IsVisible)
            {
                var errorTitle = LocalizationService.GetString("Str_StartErrorTitle", "Unable to Start PadLink");
                MessageBox.Show(this, exception.Message, errorTitle, MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        UpdateDriverHealthVisuals();
        await RefreshDashboardAsync();
    }

    private async void StopButton_Click(object sender, RoutedEventArgs e)
    {
        await StopServerAsync();
    }

    private async void RegeneratePinButton_Click(object sender, RoutedEventArgs e)
    {
        if (_server is not null)
        {
            await _server.RegeneratePinAsync();
        }

        await RefreshDashboardAsync();
    }

    private async void KickSlotButton_Click(object sender, RoutedEventArgs e)
    {
        if (_server is not null && sender is FrameworkElement { Tag: int slot })
        {
            await _server.KickAsync(slot);
        }

        await RefreshDashboardAsync();
    }

    private async void RefreshDashboard(object? sender, EventArgs e)
    {
        if (_isRefreshing)
        {
            return;
        }

        _isRefreshing = true;
        try
        {
            await RefreshDashboardAsync();
        }
        finally
        {
            _isRefreshing = false;
        }
    }

    private async Task RefreshDashboardAsync()
    {
        var status = _server is null ? null : await _server.GetStatusAsync();
        var isOnline = status is not null;

        HeaderStatusText.Text = LocalizationService.GetString(
            isOnline ? "Str_StatusOnline" : "Str_StatusOffline",
            isOnline ? "ONLINE" : "OFFLINE");
        HeaderStatusBadge.Background = isOnline ? OnlineBadgeBg : OfflineBadgeBg;
        HeaderStatusBadge.BorderBrush = isOnline ? OnlineBadgeBorder : OfflineBadgeBorder;
        HeaderStatusDot.Fill = isOnline ? OnlineTextBrush : OfflineDotBrush;
        HeaderStatusText.Foreground = isOnline ? OnlineTextBrush : OfflineTextBrush;

        _currentTcpPort = status?.TcpPort ?? DefaultTcpPort;
        var currentUdpPort = status?.UdpPort ?? DefaultUdpPort;
        PortsText.Text = $"TCP {_currentTcpPort} • UDP {currentUdpPort}";
        PinText.Text = status?.Pin ?? "------";

        var activeSlotsCount = status?.Slots.Count(s => s.State is LobbySlotState.Active or LobbySlotState.InputTimedOut) ?? 0;
        ActivePlayersCounterText.Text = LocalizationService.Format("Str_PlayersCounter", activeSlotsCount);

        if (status is not null)
        {
            for (var i = 0; i < status.Slots.Count && i < _slotRows.Length; i++)
            {
                _slotRows[i].Update(status.Slots[i]);
            }
        }
        else
        {
            for (var i = 0; i < _slotRows.Length; i++)
            {
                _slotRows[i].Update(null);
            }
        }

        StartButton.IsEnabled = status is null;
        StopButton.IsEnabled = status is not null;
        RegeneratePinButton.IsEnabled = status is not null;

        _trayManager.UpdateStatus(isOnline, activeSlotsCount);

        UpdateQrCode(status);
    }

    private void UpdateQrCode(PulgappServerStatus? status)
    {
        if (!_hasActiveLanIp ||
            status?.Pin is not { } pin ||
            IpSelectorComboBox.SelectedItem is not string selectedIp ||
            string.IsNullOrWhiteSpace(selectedIp))
        {
            QrCodeImage.Source = null;
            QrImageBackdrop.Visibility = Visibility.Collapsed;
            QrExpandBadge.Visibility = Visibility.Collapsed;
            QrPlaceholderText.Visibility = Visibility.Visible;
            if (CouchModeOverlay.Visibility == Visibility.Visible)
            {
                CouchModeOverlay.Visibility = Visibility.Collapsed;
            }

            _lastQrPin = null;
            _lastQrIp = null;
            _lastGeneratedUri = null;
            return;
        }

        if (pin == _lastQrPin && selectedIp == _lastQrIp && QrCodeImage.Source is not null)
        {
            return;
        }

        _lastQrPin = pin;
        _lastQrIp = selectedIp;

        try
        {
            _lastGeneratedUri = QrPairingPayload.Format(selectedIp, status.TcpPort, pin);
            using var qrGenerator = new QRCodeGenerator();
            using var qrCodeData = qrGenerator.CreateQrCode(_lastGeneratedUri, QRCodeGenerator.ECCLevel.M);
            using var qrCode = new PngByteQRCode(qrCodeData);
            var qrCodeBytes = qrCode.GetGraphic(20);

            using var ms = new MemoryStream(qrCodeBytes);
            var bitmap = new BitmapImage();
            bitmap.BeginInit();
            bitmap.StreamSource = ms;
            bitmap.CacheOption = BitmapCacheOption.OnLoad;
            bitmap.EndInit();
            bitmap.Freeze();

            QrCodeImage.Source = bitmap;
            QrImageBackdrop.Visibility = Visibility.Visible;
            QrExpandBadge.Visibility = Visibility.Visible;
            QrPlaceholderText.Visibility = Visibility.Collapsed;

            if (CouchModeOverlay.Visibility == Visibility.Visible)
            {
                CouchQrCodeImage.Source = bitmap;
                CouchPinText.Text = pin;
                CouchIpText.Text = $"{selectedIp} : {status.TcpPort}";
            }
        }
        catch
        {
            QrCodeImage.Source = null;
            QrImageBackdrop.Visibility = Visibility.Collapsed;
            QrExpandBadge.Visibility = Visibility.Collapsed;
            QrPlaceholderText.Visibility = Visibility.Visible;
            _lastGeneratedUri = null;
        }
    }

    private void Window_PreviewKeyDown(object sender, System.Windows.Input.KeyEventArgs e)
    {
        if (e.Key == System.Windows.Input.Key.Escape && CouchModeOverlay.Visibility == Visibility.Visible)
        {
            CouchModeOverlay.Visibility = Visibility.Collapsed;
            e.Handled = true;
        }
    }

    private void QrCode_MouseLeftButtonUp(object sender, System.Windows.Input.MouseButtonEventArgs e)
    {
        if (!_hasActiveLanIp || QrCodeImage.Source is null || IpSelectorComboBox.SelectedItem is not string selectedIp)
        {
            return;
        }

        CouchQrCodeImage.Source = QrCodeImage.Source;
        CouchPinText.Text = PinText.Text;
        CouchIpText.Text = $"{selectedIp} : {_currentTcpPort}";
        CouchModeOverlay.Visibility = Visibility.Visible;
    }

    private void CloseCouchMode_Click(object sender, RoutedEventArgs e)
    {
        CouchModeOverlay.Visibility = Visibility.Collapsed;
    }

    private void CouchModeOverlay_MouseDown(object sender, System.Windows.Input.MouseButtonEventArgs e)
    {
        CouchModeOverlay.Visibility = Visibility.Collapsed;
    }

    private void CouchModeCard_MouseDown(object sender, System.Windows.Input.MouseButtonEventArgs e)
    {
        e.Handled = true;
    }

    private async void PingSlotButton_Click(object sender, RoutedEventArgs e)
    {
        if (_server is not null && sender is FrameworkElement { Tag: int slot })
        {
            var sent = await _server.PingSlotAsync(slot);
            if (sent && sender is Button button)
            {
                ShowTemporaryButtonFeedback(button, LocalizationService.GetString("Str_SlotVibrating", "Pulsed"));
            }
        }
    }

    private void CopyPin_Click(object sender, RoutedEventArgs e)
    {
        if (!string.IsNullOrWhiteSpace(PinText.Text) && PinText.Text != "------")
        {
            System.Windows.Clipboard.SetText(PinText.Text);
            ShowTemporaryButtonFeedback(CopyPinButton, LocalizationService.GetString("Str_Copied", "Copied"));
        }
    }

    private void CopyUri_Click(object sender, RoutedEventArgs e)
    {
        if (!string.IsNullOrWhiteSpace(_lastGeneratedUri))
        {
            System.Windows.Clipboard.SetText(_lastGeneratedUri);
            ShowTemporaryButtonFeedback(CopyUriButton, LocalizationService.GetString("Str_Copied", "Copied"));
        }
    }

    private static void ShowTemporaryButtonFeedback(Button button, string feedbackText)
    {
        var originalContent = button.Content;
        if (originalContent is System.Windows.Controls.StackPanel)
        {
            // Keep icon-based slot buttons untouched to avoid losing DynamicResource binding.
            return;
        }

        button.Content = feedbackText;
        var timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1.5) };
        timer.Tick += (_, _) =>
        {
            button.Content = originalContent;
            timer.Stop();
        };
        timer.Start();
    }

    private void IpSelectorComboBox_SelectionChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
    {
        if (_isInitializing)
        {
            return;
        }

        _lastQrIp = null;
        _ = RefreshDashboardAsync();
    }

    private void OpenNetworkSettings_Click(object sender, RoutedEventArgs e) => LaunchSafeUri(NetworkSettingsUri);

    private void OpenDriverDownload_Click(object sender, RoutedEventArgs e) => LaunchSafeUri(ViGEmBusReleaseUrl);

    private void RecheckNetwork_Click(object sender, RoutedEventArgs e)
    {
        RefreshNetworkAndAddresses();
        _ = RefreshDashboardAsync();
    }

    private void RecheckDriver_Click(object sender, RoutedEventArgs e)
    {
        _ = CheckDriverHealthAsync();
    }

    private static void LaunchSafeUri(string targetUri)
    {
        if (!Uri.TryCreate(targetUri, UriKind.Absolute, out var parsed) ||
            (parsed.Scheme != Uri.UriSchemeHttps && !string.Equals(parsed.Scheme, "ms-settings", StringComparison.OrdinalIgnoreCase)))
        {
            return;
        }

        try
        {
            Process.Start(new ProcessStartInfo(parsed.AbsoluteUri) { UseShellExecute = true });
        }
        catch
        {
            // Do not crash if shell handler is unavailable.
        }
    }

    private void StartWithWindows_Changed(object sender, RoutedEventArgs e)
    {
        if (_isInitializing)
        {
            return;
        }

        _settings.StartWithWindows = StartWithWindowsCheckBox.IsChecked == true;
        WindowsStartupManager.SetStartup(_settings.StartWithWindows, _settings.StartMinimized);
        SettingsManager.Save(_settings);
    }

    private void MinimizeToTray_Changed(object sender, RoutedEventArgs e)
    {
        if (_isInitializing)
        {
            return;
        }

        _settings.MinimizeToTrayOnClose = MinimizeToTrayCheckBox.IsChecked == true;
        SettingsManager.Save(_settings);
    }

    private void AutoStartServer_Changed(object sender, RoutedEventArgs e)
    {
        if (_isInitializing)
        {
            return;
        }

        _settings.AutoStartServer = AutoStartServerCheckBox.IsChecked == true;
        SettingsManager.Save(_settings);
    }

    private void MinimizeWindow_Click(object sender, RoutedEventArgs e)
    {
        WindowState = WindowState.Minimized;
    }

    private void MaximizeRestoreWindow_Click(object sender, RoutedEventArgs e)
    {
        WindowState = WindowState == WindowState.Maximized ? WindowState.Normal : WindowState.Maximized;
    }

    private void CloseWindow_Click(object sender, RoutedEventArgs e)
    {
        Close();
    }

    private void Window_StateChanged(object? sender, EventArgs e)
    {
        UpdateMaximizeRestoreVisuals();

        if (WindowState == WindowState.Minimized && _settings.MinimizeToTrayOnClose)
        {
            Hide();
        }
    }

    private void UpdateMaximizeRestoreVisuals()
    {
        var isMaximized = WindowState == WindowState.Maximized;
        RootChromeBorder.BorderThickness = isMaximized ? new Thickness(0) : new Thickness(1);
        MaximizeRestoreIcon.Data = isMaximized ? RestoreIconGeometry : MaximizeIconGeometry;
        MaximizeRestoreButton.ToolTip = LocalizationService.GetString(
            isMaximized ? "Str_WinRestore" : "Str_WinMaximize",
            isMaximized ? "Restore" : "Maximize");
    }

    private async void Window_Closing(object? sender, CancelEventArgs e)
    {
        if (_isClosing)
        {
            return;
        }

        if (!_isExplicitExit && _settings.MinimizeToTrayOnClose)
        {
            e.Cancel = true;
            Hide();
            _trayManager.ShowNotification(
                LocalizationService.GetString("Str_TrayMinimizedTitle", "PadLink"),
                LocalizationService.GetString("Str_TrayMinimizedBody", "PadLink is still running in the system tray."));
            return;
        }

        _isClosing = true;
        LocalizationService.LanguageChanged -= OnLanguageChanged;
        _refreshTimer.Stop();
        _trayManager.Dispose();

        if (_server is null)
        {
            _controllerFactory?.Dispose();
            _controllerFactory = null;
            return;
        }

        e.Cancel = true;
        await StopServerAsync(refreshUi: false);
        _ = Dispatcher.BeginInvoke(Close);
    }

    private async Task StopServerAsync(bool refreshUi = true)
    {
        if (_server is not null)
        {
            await _server.DisposeAsync();
            _server = null;
        }

        _controllerFactory?.Dispose();
        _controllerFactory = null;

        if (refreshUi)
        {
            await RefreshDashboardAsync();
        }
    }

    private static List<string> GetCandidateIpv4Addresses() =>
        NetworkInterface.GetAllNetworkInterfaces()
            .Where(networkInterface =>
                networkInterface.OperationalStatus == OperationalStatus.Up &&
                networkInterface.NetworkInterfaceType is not NetworkInterfaceType.Loopback and not NetworkInterfaceType.Tunnel)
            .SelectMany(networkInterface => networkInterface.GetIPProperties().UnicastAddresses)
            .Select(address => address.Address)
            .Where(address =>
                address.AddressFamily == System.Net.Sockets.AddressFamily.InterNetwork &&
                !IPAddress.IsLoopback(address))
            .Select(address => address.ToString())
            .Distinct(StringComparer.Ordinal)
            .OrderBy(ip => ip.StartsWith("192.168.", StringComparison.Ordinal) ? 0
                : ip.StartsWith("10.", StringComparison.Ordinal) ? 1
                : ip.StartsWith("172.", StringComparison.Ordinal) ? 2
                : 3)
            .ThenBy(ip => ip, StringComparer.Ordinal)
            .ToList();

    private static SolidColorBrush CreateFrozenBrush(byte r, byte g, byte b)
    {
        var brush = new SolidColorBrush(Color.FromRgb(r, g, b));
        brush.Freeze();
        return brush;
    }

    private static void ApplyImmersiveDarkMode(IntPtr hwnd)
    {
        try
        {
            var useDarkMode = 1;
            if (DwmSetWindowAttribute(hwnd, DwmwaUseImmersiveDarkMode, ref useDarkMode, sizeof(int)) != 0)
            {
                _ = DwmSetWindowAttribute(hwnd, DwmwaUseImmersiveDarkModeBefore20H1, ref useDarkMode, sizeof(int));
            }
        }
        catch
        {
            // Older OS versions may not support DWM dark mode attributes.
        }
    }

    private static IntPtr WindowProc(IntPtr hwnd, int msg, IntPtr wParam, IntPtr lParam, ref bool handled)
    {
        if (msg == WmGetMinMaxInfo)
        {
            ApplyWorkAreaMaxBounds(hwnd, lParam);
            handled = true;
        }

        return IntPtr.Zero;
    }

    private static void ApplyWorkAreaMaxBounds(IntPtr hwnd, IntPtr lParam)
    {
        var monitor = MonitorFromWindow(hwnd, MonitorDefaultToNearest);
        if (monitor == IntPtr.Zero)
        {
            return;
        }

        var monitorInfo = new MonitorInfo { cbSize = Marshal.SizeOf<MonitorInfo>() };
        if (!GetMonitorInfo(monitor, ref monitorInfo))
        {
            return;
        }

        var mmi = Marshal.PtrToStructure<MinMaxInfo>(lParam);
        var work = monitorInfo.rcWork;
        var full = monitorInfo.rcMonitor;

        mmi.ptMaxPosition.X = Math.Abs(work.Left - full.Left);
        mmi.ptMaxPosition.Y = Math.Abs(work.Top - full.Top);
        mmi.ptMaxSize.X = Math.Abs(work.Right - work.Left);
        mmi.ptMaxSize.Y = Math.Abs(work.Bottom - work.Top);

        Marshal.StructureToPtr(mmi, lParam, fDeleteOld: true);
    }

    [DllImport("dwmapi.dll")]
    private static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int pvAttribute, int cbAttribute);

    [DllImport("user32.dll")]
    private static extern IntPtr MonitorFromWindow(IntPtr hwnd, uint dwFlags);

    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetMonitorInfo(IntPtr hMonitor, ref MonitorInfo lpmi);

    [StructLayout(LayoutKind.Sequential)]
    private struct NativePoint
    {
        public int X;
        public int Y;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct MinMaxInfo
    {
        public NativePoint ptReserved;
        public NativePoint ptMaxSize;
        public NativePoint ptMaxPosition;
        public NativePoint ptMinTrackSize;
        public NativePoint ptMaxTrackSize;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct NativeRect
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct MonitorInfo
    {
        public int cbSize;
        public NativeRect rcMonitor;
        public NativeRect rcWork;
        public uint dwFlags;
    }

    private enum DriverHealthState
    {
        Checking = 0,
        Available = 1,
        Unavailable = 2,
    }

    private sealed class SlotDashboardRow : INotifyPropertyChanged
    {
        private static readonly SolidColorBrush FreeCardBg = CreateFrozenBrush(0x14, 0x13, 0x11);
        private static readonly SolidColorBrush FreeCardBorder = CreateFrozenBrush(0x28, 0x25, 0x21);
        private static readonly SolidColorBrush ActiveX360CardBg = CreateFrozenBrush(0x14, 0x1B, 0x17);
        private static readonly SolidColorBrush ActiveX360CardBorder = CreateFrozenBrush(0x28, 0x5C, 0x41);
        private static readonly SolidColorBrush ActiveDs4CardBg = CreateFrozenBrush(0x14, 0x18, 0x22);
        private static readonly SolidColorBrush ActiveDs4CardBorder = CreateFrozenBrush(0x28, 0x48, 0x7A);
        private static readonly SolidColorBrush TimeoutCardBg = CreateFrozenBrush(0x1F, 0x1A, 0x11);
        private static readonly SolidColorBrush TimeoutCardBorder = CreateFrozenBrush(0x60, 0x4D, 0x16);
        private static readonly SolidColorBrush ReservedCardBg = CreateFrozenBrush(0x22, 0x18, 0x12);
        private static readonly SolidColorBrush ReservedCardBorder = CreateFrozenBrush(0x6B, 0x42, 0x1D);

        private static readonly SolidColorBrush FreeStatusBg = CreateFrozenBrush(0x0C, 0x0C, 0x0B);
        private static readonly SolidColorBrush FreeStatusBorder = CreateFrozenBrush(0x31, 0x2E, 0x29);
        private static readonly SolidColorBrush FreeStatusFg = CreateFrozenBrush(0x6F, 0x6A, 0x61);

        private static readonly SolidColorBrush ActiveX360StatusBg = CreateFrozenBrush(0x12, 0x22, 0x1A);
        private static readonly SolidColorBrush ActiveX360StatusBorder = CreateFrozenBrush(0x34, 0xC7, 0x7B);
        private static readonly SolidColorBrush ActiveX360StatusFg = CreateFrozenBrush(0x34, 0xC7, 0x7B);

        private static readonly SolidColorBrush ActiveDs4StatusBg = CreateFrozenBrush(0x14, 0x1E, 0x30);
        private static readonly SolidColorBrush ActiveDs4StatusBorder = CreateFrozenBrush(0x3B, 0x82, 0xF6);
        private static readonly SolidColorBrush ActiveDs4StatusFg = CreateFrozenBrush(0x3B, 0x82, 0xF6);

        private static readonly SolidColorBrush WarningStatusBg = CreateFrozenBrush(0x27, 0x20, 0x0F);
        private static readonly SolidColorBrush WarningStatusBorder = CreateFrozenBrush(0xEA, 0xB3, 0x08);
        private static readonly SolidColorBrush WarningStatusFg = CreateFrozenBrush(0xEA, 0xB3, 0x08);

        private static readonly SolidColorBrush AmberStatusBg = CreateFrozenBrush(0x2A, 0x1D, 0x12);
        private static readonly SolidColorBrush AmberStatusBorder = CreateFrozenBrush(0xF4, 0x7B, 0x20);
        private static readonly SolidColorBrush AmberStatusFg = CreateFrozenBrush(0xF4, 0x7B, 0x20);

        private static readonly SolidColorBrush PrimaryText = CreateFrozenBrush(0xF2, 0xEF, 0xE9);
        private static readonly SolidColorBrush SecondaryText = CreateFrozenBrush(0xA6, 0xA0, 0x95);
        private static readonly SolidColorBrush MutedText = CreateFrozenBrush(0x6F, 0x6A, 0x61);

        private static readonly SolidColorBrush X360Accent = CreateFrozenBrush(0x34, 0xC7, 0x7B);
        private static readonly SolidColorBrush Ds4Accent = CreateFrozenBrush(0x3B, 0x82, 0xF6);

        private static readonly SolidColorBrush BtnOffBg = CreateFrozenBrush(0x14, 0x13, 0x11);
        private static readonly SolidColorBrush BtnOffBorder = CreateFrozenBrush(0x31, 0x2E, 0x29);
        private static readonly SolidColorBrush BtnOffFg = CreateFrozenBrush(0x6F, 0x6A, 0x61);

        private static readonly SolidColorBrush BtnXboxOnBg = CreateFrozenBrush(0x12, 0x2A, 0x1E);
        private static readonly SolidColorBrush BtnXboxOnBorder = CreateFrozenBrush(0x34, 0xC7, 0x7B);
        private static readonly SolidColorBrush BtnXboxOnFg = CreateFrozenBrush(0x34, 0xC7, 0x7B);

        private static readonly SolidColorBrush BtnDs4OnBg = CreateFrozenBrush(0x14, 0x23, 0x3C);
        private static readonly SolidColorBrush BtnDs4OnBorder = CreateFrozenBrush(0x3B, 0x82, 0xF6);
        private static readonly SolidColorBrush BtnDs4OnFg = CreateFrozenBrush(0x3B, 0x82, 0xF6);

        private PulgappSlotStatus? _status;

        public event PropertyChangedEventHandler? PropertyChanged;

        public SlotDashboardRow(int slotNumber)
        {
            SlotNumber = slotNumber;
            SlotCode = $"S{slotNumber:00}";
        }

        public int SlotNumber { get; }
        public string SlotCode { get; }
        public bool IsXbox => SlotNumber <= 4;

        public bool IsConnected => _status?.State is LobbySlotState.Active;
        public bool IsTimeout => _status?.State is LobbySlotState.InputTimedOut;
        public bool IsReserved => _status?.State is LobbySlotState.Reserved;
        public bool IsFree => _status is null || _status.State is LobbySlotState.Free;

        public Brush AccentLedBrush => IsXbox ? X360Accent : Ds4Accent;

        public Brush StatusLedBrush => IsConnected
            ? AccentLedBrush
            : (IsTimeout ? WarningStatusFg : (IsReserved ? AmberStatusFg : MutedText));

        public string ClientNameDisplay => IsFree
            ? LocalizationService.GetString("Str_SlotAvailable", "Available")
            : (IsReserved
                ? LocalizationService.GetString("Str_SlotReservedName", "Reserved slot")
                : _status!.ClientName);

        public string IpAddressDisplay => IsFree
            ? LocalizationService.GetString("Str_SlotWaiting", "Waiting for link")
            : _status!.SourceIpAddress;

        public Brush ClientForeground => IsConnected
            ? PrimaryText
            : (IsTimeout ? WarningStatusFg : (IsReserved ? AmberStatusFg : SecondaryText));

        public string ConnectionStateDisplay => IsConnected
            ? LocalizationService.GetString("Str_SlotStateActive", "ACTIVE")
            : (IsTimeout
                ? LocalizationService.GetString("Str_SlotStateTimeout", "TIMEOUT")
                : (IsReserved
                    ? LocalizationService.GetString("Str_SlotStateReserved", "LEASE 15s")
                    : LocalizationService.GetString("Str_SlotStateFree", "FREE")));

        public Brush StatusBackground => IsConnected
            ? (IsXbox ? ActiveX360StatusBg : ActiveDs4StatusBg)
            : (IsTimeout ? WarningStatusBg : (IsReserved ? AmberStatusBg : FreeStatusBg));

        public Brush StatusBorder => IsConnected
            ? (IsXbox ? ActiveX360StatusBorder : ActiveDs4StatusBorder)
            : (IsTimeout ? WarningStatusBorder : (IsReserved ? AmberStatusBorder : FreeStatusBorder));

        public Brush StatusForeground => IsConnected
            ? (IsXbox ? ActiveX360StatusFg : ActiveDs4StatusFg)
            : (IsTimeout ? WarningStatusFg : (IsReserved ? AmberStatusFg : FreeStatusFg));

        public Brush CardBackground => IsConnected
            ? (IsXbox ? ActiveX360CardBg : ActiveDs4CardBg)
            : (IsTimeout ? TimeoutCardBg : (IsReserved ? ReservedCardBg : FreeCardBg));

        public Brush CardBorder => IsConnected
            ? (IsXbox ? ActiveX360CardBorder : ActiveDs4CardBorder)
            : (IsTimeout ? TimeoutCardBorder : (IsReserved ? ReservedCardBorder : FreeCardBorder));

        public string MetricsDisplay => IsConnected
            ? $"{_status!.PacketRate:0} Hz"
            : "—";

        public Brush MetricsForeground => IsConnected ? PrimaryText : MutedText;

        public bool CanKick => _status?.CanKick ?? false;
        public bool CanPing => IsConnected;
        public double TelemetryOpacity => IsConnected ? 1.0 : 0.35;

        // Stick position: Canvas 20x20, Dot 6x6 -> Center is (7, 7), radius 7.
        public double LeftStickDotX => _status?.LastState is { } s ? Math.Clamp(7.0 + (s.LeftX / 32768.0) * 7.0, 0.0, 14.0) : 7.0;
        public double LeftStickDotY => _status?.LastState is { } s ? Math.Clamp(7.0 - (s.LeftY / 32768.0) * 7.0, 0.0, 14.0) : 7.0;
        public double RightStickDotX => _status?.LastState is { } s ? Math.Clamp(7.0 + (s.RightX / 32768.0) * 7.0, 0.0, 14.0) : 7.0;
        public double RightStickDotY => _status?.LastState is { } s ? Math.Clamp(7.0 - (s.RightY / 32768.0) * 7.0, 0.0, 14.0) : 7.0;

        // Triggers: inner width 0..24 (26px border with 1px stroke each side).
        public double LeftTriggerBarWidth => _status?.LastState is { } s ? Math.Clamp((s.LeftTrigger / 65535.0) * 24.0, 0.0, 24.0) : 0.0;
        public double RightTriggerBarWidth => _status?.LastState is { } s ? Math.Clamp((s.RightTrigger / 65535.0) * 24.0, 0.0, 24.0) : 0.0;

        public Brush StickDotBrush => IsConnected ? AccentLedBrush : MutedText;
        public Brush TriggerBrush => IsConnected ? AccentLedBrush : MutedText;

        public bool HasButtonPressed => IsConnected && _status?.LastState is { } s && s.Buttons != 0;
        public Brush ButtonBadgeBackground => HasButtonPressed ? (IsXbox ? BtnXboxOnBg : BtnDs4OnBg) : BtnOffBg;
        public Brush ButtonBadgeBorder => HasButtonPressed ? (IsXbox ? BtnXboxOnBorder : BtnDs4OnBorder) : BtnOffBorder;
        public Brush ButtonBadgeForeground => HasButtonPressed ? (IsXbox ? BtnXboxOnFg : BtnDs4OnFg) : BtnOffFg;

        public void Update(PulgappSlotStatus? status)
        {
            _status = status;
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(string.Empty));
        }

        public void NotifyLocalizationChanged()
        {
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(string.Empty));
        }
    }
}
