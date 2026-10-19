using System.ComponentModel;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using Pulgapp.Server.App.Settings;
using Pulgapp.Server.App.Startup;
using Pulgapp.Server.App.Tray;
using Pulgapp.Server.Core;
using Pulgapp.Server.Infrastructure;
using Pulgapp.Server.Protocol;
using QRCoder;
using Brush = System.Windows.Media.Brush;
using Color = System.Windows.Media.Color;

namespace Pulgapp.Server.App;

public partial class MainWindow : Window
{
    private readonly DispatcherTimer _refreshTimer;
    private readonly AppSettings _settings;
    private readonly SystemTrayManager _trayManager;
    private readonly SlotDashboardRow[] _slotRows = Enumerable.Range(1, 8).Select(slot => new SlotDashboardRow(slot)).ToArray();
    private bool _isRefreshing;
    private PulgappServer? _server;
    private X360VirtualControllerFactory? _controllerFactory;
    private string _driverStatus = "No verificado";
    private bool _isClosing;
    private bool _isExplicitExit;
    private string? _lastQrPin;
    private string? _lastQrIp;
    private string? _lastGeneratedUri;

    public MainWindow(bool startMinimized = false)
    {
        InitializeComponent();

        _settings = SettingsManager.Load();
        StartWithWindowsCheckBox.IsChecked = _settings.StartWithWindows;
        MinimizeToTrayCheckBox.IsChecked = _settings.MinimizeToTrayOnClose;
        AutoStartServerCheckBox.IsChecked = _settings.AutoStartServer;

        _trayManager = new SystemTrayManager(
            onOpenRequested: () => Dispatcher.Invoke(RestoreFromTray),
            onExitRequested: () => Dispatcher.Invoke(ExitApplication));

        var ips = GetCandidateIpv4Addresses().ToList();
        AddressesText.Text = string.Join(" • ", ips);
        IpSelectorComboBox.ItemsSource = ips;
        if (ips.Count > 0)
        {
            IpSelectorComboBox.SelectedIndex = 0;
        }

        SlotsItemsControl.ItemsSource = _slotRows;

        _refreshTimer = new DispatcherTimer(TimeSpan.FromMilliseconds(33), DispatcherPriority.Normal, RefreshDashboard, Dispatcher);
        _refreshTimer.Start();
        RefreshDashboard(this, EventArgs.Empty);

        if (startMinimized)
        {
            WindowState = WindowState.Minimized;
            Hide();
        }

        if (_settings.AutoStartServer || startMinimized)
        {
            _ = StartServerCoreAsync();
        }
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

    private async void StartButton_Click(object sender, RoutedEventArgs e)
    {
        await StartServerCoreAsync();
    }

    private async Task StartServerCoreAsync()
    {
        if (_server is not null)
        {
            return;
        }

        try
        {
            _controllerFactory = new X360VirtualControllerFactory();
            _driverStatus = "Disponible";
            var coordinator = new SessionCoordinator(_controllerFactory, TimeProvider.System);
            _server = new PulgappServer(new PulgappServerOptions(), coordinator);
            await _server.StartAsync();
        }
        catch (Exception exception)
        {
            _server = null;
            _controllerFactory?.Dispose();
            _controllerFactory = null;
            _driverStatus = "No disponible";
            if (IsVisible)
            {
                System.Windows.MessageBox.Show(this, exception.Message, "Error al iniciar Pulgapp", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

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

        HeaderStatusText.Text = isOnline ? "ONLINE" : "OFFLINE";
        HeaderStatusBadge.Background = new SolidColorBrush(isOnline ? Color.FromRgb(0x16, 0x38, 0x24) : Color.FromRgb(0x28, 0x2C, 0x36));
        HeaderStatusBadge.BorderBrush = new SolidColorBrush(isOnline ? Color.FromRgb(0x4A, 0xDE, 0x80) : Color.FromRgb(0x64, 0x74, 0x8B));
        HeaderStatusDot.Fill = new SolidColorBrush(isOnline ? Color.FromRgb(0x4A, 0xDE, 0x80) : Color.FromRgb(0x64, 0x74, 0x8B));
        HeaderStatusText.Foreground = new SolidColorBrush(isOnline ? Color.FromRgb(0x4A, 0xDE, 0x80) : Color.FromRgb(0x94, 0xA3, 0xB8));

        DriverStatusText.Text = _driverStatus;
        DriverStatusText.Foreground = new SolidColorBrush(_driverStatus == "Disponible" ? Color.FromRgb(0x4A, 0xDE, 0x80) : Color.FromRgb(0xF8, 0x71, 0x71));

        PortsText.Text = status is null ? "TCP 26760 • UDP 26761" : $"TCP {status.TcpPort} • UDP {status.UdpPort}";
        PinText.Text = status?.Pin ?? "------";

        var activeSlotsCount = status?.Slots.Count(s => s.State is LobbySlotState.Active or LobbySlotState.InputTimedOut) ?? 0;
        ActivePlayersCounterText.Text = $"{activeSlotsCount} / 8 jugadores";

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

        _trayManager.UpdateStatus(isOnline ? $"En ejecución ({activeSlotsCount}/8)" : "Detenido");

        UpdateQrCode(status);
    }

    private void UpdateQrCode(PulgappServerStatus? status)
    {
        if (status?.Pin is not { } pin || IpSelectorComboBox.SelectedItem is not string selectedIp ||
            string.IsNullOrWhiteSpace(selectedIp) || selectedIp.Contains("No active", StringComparison.OrdinalIgnoreCase))
        {
            QrCodeImage.Source = null;
            QrCodeImage.Visibility = Visibility.Collapsed;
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
            QrCodeImage.Visibility = Visibility.Visible;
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
            QrCodeImage.Visibility = Visibility.Collapsed;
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
        if (QrCodeImage.Source is not null)
        {
            CouchQrCodeImage.Source = QrCodeImage.Source;
            CouchPinText.Text = PinText.Text;
            CouchIpText.Text = $"{IpSelectorComboBox.SelectedItem} : {PortsText.Text}";
            CouchModeOverlay.Visibility = Visibility.Visible;
        }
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
            if (sent && sender is System.Windows.Controls.Button btn)
            {
                ShowCopyFeedback(btn, "¡Vibrando!");
            }
        }
    }

    private void CopyPin_Click(object sender, RoutedEventArgs e)
    {
        if (!string.IsNullOrWhiteSpace(PinText.Text) && PinText.Text != "------")
        {
            System.Windows.Clipboard.SetText(PinText.Text);
            ShowCopyFeedback(CopyPinButton, "¡Copiado!");
        }
    }

    private void CopyUri_Click(object sender, RoutedEventArgs e)
    {
        if (!string.IsNullOrWhiteSpace(_lastGeneratedUri))
        {
            System.Windows.Clipboard.SetText(_lastGeneratedUri);
            ShowCopyFeedback(CopyUriButton, "¡Copiado!");
        }
    }

    private static void ShowCopyFeedback(System.Windows.Controls.Button button, string feedbackText)
    {
        var originalContent = button.Content;
        button.Content = feedbackText;
        var timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1.5) };
        timer.Tick += (s, ev) =>
        {
            button.Content = originalContent;
            timer.Stop();
        };
        timer.Start();
    }

    private void IpSelectorComboBox_SelectionChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
    {
        _lastQrIp = null;
        _ = RefreshDashboardAsync();
    }

    private void StartWithWindows_Changed(object sender, RoutedEventArgs e)
    {
        _settings.StartWithWindows = StartWithWindowsCheckBox.IsChecked == true;
        WindowsStartupManager.SetStartup(_settings.StartWithWindows, _settings.StartMinimized);
        SettingsManager.Save(_settings);
    }

    private void MinimizeToTray_Changed(object sender, RoutedEventArgs e)
    {
        _settings.MinimizeToTrayOnClose = MinimizeToTrayCheckBox.IsChecked == true;
        SettingsManager.Save(_settings);
    }

    private void AutoStartServer_Changed(object sender, RoutedEventArgs e)
    {
        _settings.AutoStartServer = AutoStartServerCheckBox.IsChecked == true;
        SettingsManager.Save(_settings);
    }

    private void Window_StateChanged(object? sender, EventArgs e)
    {
        if (WindowState == WindowState.Minimized && _settings.MinimizeToTrayOnClose)
        {
            Hide();
        }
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
            _trayManager.ShowNotification("Pulgapp", "Pulgapp continúa ejecutándose en la bandeja del sistema. Clic derecho para salir.");
            return;
        }

        e.Cancel = true;
        _isClosing = true;
        _refreshTimer.Stop();
        _trayManager.Dispose();
        await StopServerAsync();
        Close();
    }

    private async Task StopServerAsync()
    {
        if (_server is not null)
        {
            await _server.DisposeAsync();
            _server = null;
        }

        _controllerFactory?.Dispose();
        _controllerFactory = null;
        await RefreshDashboardAsync();
    }

    private static IEnumerable<string> GetCandidateIpv4Addresses() =>
        NetworkInterface.GetAllNetworkInterfaces()
            .Where(networkInterface => networkInterface.OperationalStatus == OperationalStatus.Up && networkInterface.NetworkInterfaceType != NetworkInterfaceType.Loopback)
            .SelectMany(networkInterface => networkInterface.GetIPProperties().UnicastAddresses)
            .Select(address => address.Address)
            .Where(address => address.AddressFamily == System.Net.Sockets.AddressFamily.InterNetwork && !IPAddress.IsLoopback(address))
            .Select(address => address.ToString())
            .Distinct(StringComparer.Ordinal)
            .DefaultIfEmpty("No se encontró dirección LAN IPv4.");

    private sealed class SlotDashboardRow : INotifyPropertyChanged
    {
        private static readonly SolidColorBrush FreeCardBg = CreateFrozenBrush(0x14, 0x17, 0x20);
        private static readonly SolidColorBrush FreeCardBorder = CreateFrozenBrush(0x22, 0x28, 0x36);
        private static readonly SolidColorBrush ActiveCardBg = CreateFrozenBrush(0x16, 0x20, 0x1A);
        private static readonly SolidColorBrush ActiveCardBorder = CreateFrozenBrush(0x22, 0x54, 0x34);
        private static readonly SolidColorBrush TimeoutCardBg = CreateFrozenBrush(0x22, 0x1C, 0x16);
        private static readonly SolidColorBrush TimeoutCardBorder = CreateFrozenBrush(0x5A, 0x38, 0x16);
        private static readonly SolidColorBrush ReservedCardBg = CreateFrozenBrush(0x1E, 0x19, 0x26);
        private static readonly SolidColorBrush ReservedCardBorder = CreateFrozenBrush(0x4C, 0x2D, 0x6A);

        private static readonly SolidColorBrush FreeStatusBg = CreateFrozenBrush(0x1A, 0x20, 0x2C);
        private static readonly SolidColorBrush FreeStatusBorder = CreateFrozenBrush(0x33, 0x41, 0x55);
        private static readonly SolidColorBrush FreeStatusFg = CreateFrozenBrush(0x64, 0x74, 0x8B);

        private static readonly SolidColorBrush ActiveStatusBg = CreateFrozenBrush(0x14, 0x38, 0x23);
        private static readonly SolidColorBrush ActiveStatusBorder = CreateFrozenBrush(0x22, 0xC5, 0x5E);
        private static readonly SolidColorBrush ActiveStatusFg = CreateFrozenBrush(0x4A, 0xDE, 0x80);

        private static readonly SolidColorBrush TimeoutStatusBg = CreateFrozenBrush(0x3D, 0x26, 0x10);
        private static readonly SolidColorBrush TimeoutStatusBorder = CreateFrozenBrush(0xF5, 0x9E, 0x0B);
        private static readonly SolidColorBrush TimeoutStatusFg = CreateFrozenBrush(0xFB, 0xBF, 0x24);

        private static readonly SolidColorBrush ReservedStatusBg = CreateFrozenBrush(0x32, 0x1F, 0x45);
        private static readonly SolidColorBrush ReservedStatusBorder = CreateFrozenBrush(0xA8, 0x55, 0xF7);
        private static readonly SolidColorBrush ReservedStatusFg = CreateFrozenBrush(0xC0, 0x84, 0xFC);

        private static readonly SolidColorBrush TextWhite = CreateFrozenBrush(0xF8, 0xFA, 0xFC);
        private static readonly SolidColorBrush TextMuted = CreateFrozenBrush(0x64, 0x74, 0x8B);
        private static readonly SolidColorBrush TextAmber = CreateFrozenBrush(0xFD, 0xE6, 0x8A);
        private static readonly SolidColorBrush TextPurple = CreateFrozenBrush(0xE9, 0xD5, 0xFF);

        private static readonly SolidColorBrush XboxStickDot = CreateFrozenBrush(0x4A, 0xDE, 0x80);
        private static readonly SolidColorBrush Ds4StickDot = CreateFrozenBrush(0x38, 0xBD, 0xF8);

        private static readonly SolidColorBrush XboxTrigger = CreateFrozenBrush(0x22, 0xC5, 0x5E);
        private static readonly SolidColorBrush Ds4Trigger = CreateFrozenBrush(0x02, 0x84, 0xC7);

        private static readonly SolidColorBrush BtnOffBg = CreateFrozenBrush(0x14, 0x18, 0x22);
        private static readonly SolidColorBrush BtnOffBorder = CreateFrozenBrush(0x28, 0x31, 0x42);
        private static readonly SolidColorBrush BtnOffFg = CreateFrozenBrush(0x47, 0x55, 0x69);

        private static readonly SolidColorBrush BtnXboxOnBg = CreateFrozenBrush(0x1E, 0x4B, 0x27);
        private static readonly SolidColorBrush BtnXboxOnBorder = CreateFrozenBrush(0x4A, 0xDE, 0x80);
        private static readonly SolidColorBrush BtnXboxOnFg = CreateFrozenBrush(0x4A, 0xDE, 0x80);

        private static readonly SolidColorBrush BtnDs4OnBg = CreateFrozenBrush(0x1A, 0x3E, 0x66);
        private static readonly SolidColorBrush BtnDs4OnBorder = CreateFrozenBrush(0x38, 0xBD, 0xF8);
        private static readonly SolidColorBrush BtnDs4OnFg = CreateFrozenBrush(0x38, 0xBD, 0xF8);

        private PulgappSlotStatus? _status;

        public event PropertyChangedEventHandler? PropertyChanged;

        public SlotDashboardRow(int slotNumber)
        {
            SlotNumber = slotNumber;
        }

        public int SlotNumber { get; }
        public bool IsXbox => SlotNumber <= 4;
        public bool IsDs4 => SlotNumber > 4;

        public string PlayerBadge => $"P{SlotNumber} • {(IsXbox ? "X360" : "DS4")}";

        public Style? BadgeStyle => System.Windows.Application.Current?.TryFindResource(IsXbox ? "XboxBadge" : "Ds4Badge") as Style;

        public bool IsConnected => _status?.State is LobbySlotState.Active;
        public bool IsTimeout => _status?.State is LobbySlotState.InputTimedOut;
        public bool IsReserved => _status?.State is LobbySlotState.Reserved;
        public bool IsFree => _status is null || _status.State is LobbySlotState.Free;

        public string ClientNameDisplay => _status is not null && !IsFree
            ? _status.ClientName
            : "Ranura disponible";

        public string IpAddressDisplay => _status is not null && !IsFree
            ? _status.SourceIpAddress
            : "Esperando conexión...";

        public Brush ClientForeground => IsConnected ? TextWhite : (IsTimeout ? TextAmber : (IsReserved ? TextPurple : TextMuted));

        public string ConnectionStateDisplay => IsConnected
            ? "Activo"
            : (IsTimeout
                ? "Timeout"
                : (IsReserved ? "Reservado (15s)" : "Libre"));

        public Brush StatusBackground => IsConnected
            ? ActiveStatusBg
            : (IsTimeout ? TimeoutStatusBg : (IsReserved ? ReservedStatusBg : FreeStatusBg));

        public Brush StatusBorder => IsConnected
            ? ActiveStatusBorder
            : (IsTimeout ? TimeoutStatusBorder : (IsReserved ? ReservedStatusBorder : FreeStatusBorder));

        public Brush StatusForeground => IsConnected
            ? ActiveStatusFg
            : (IsTimeout ? TimeoutStatusFg : (IsReserved ? ReservedStatusFg : FreeStatusFg));

        public string MetricsDisplay => IsConnected
            ? $"{_status!.PacketRate:0} Hz"
            : (IsTimeout ? "Timeout" : (IsReserved ? "Lease (15s)" : "—"));

        public string XInputIndexDisplay => IsXbox
            ? $"XInput #{SlotNumber - 1}"
            : "DirectInput / HID";

        public Brush CardBackground => IsConnected
            ? ActiveCardBg
            : (IsTimeout ? TimeoutCardBg : (IsReserved ? ReservedCardBg : FreeCardBg));

        public Brush CardBorder => IsConnected
            ? ActiveCardBorder
            : (IsTimeout ? TimeoutCardBorder : (IsReserved ? ReservedCardBorder : FreeCardBorder));

        public bool CanKick => _status?.CanKick ?? false;
        public bool CanPing => IsConnected;

        public Visibility InputMonitorVisibility => IsConnected ? Visibility.Visible : Visibility.Collapsed;
        public Visibility NoInputVisibility => IsConnected ? Visibility.Collapsed : Visibility.Visible;

        // Stick position: Canvas 20x20, Dot 6x6 -> Center is (7, 7), radius 7
        public double LeftStickDotX => _status?.LastState is { } s ? Math.Clamp(7.0 + (s.LeftX / 32768.0) * 7.0, 0.0, 14.0) : 7.0;
        public double LeftStickDotY => _status?.LastState is { } s ? Math.Clamp(7.0 - (s.LeftY / 32768.0) * 7.0, 0.0, 14.0) : 7.0;
        public double RightStickDotX => _status?.LastState is { } s ? Math.Clamp(7.0 + (s.RightX / 32768.0) * 7.0, 0.0, 14.0) : 7.0;
        public double RightStickDotY => _status?.LastState is { } s ? Math.Clamp(7.0 - (s.RightY / 32768.0) * 7.0, 0.0, 14.0) : 7.0;

        // Triggers: width 0..28
        public double LeftTriggerBarWidth => _status?.LastState is { } s ? Math.Clamp((s.LeftTrigger / 65535.0) * 28.0, 0.0, 28.0) : 0.0;
        public double RightTriggerBarWidth => _status?.LastState is { } s ? Math.Clamp((s.RightTrigger / 65535.0) * 28.0, 0.0, 28.0) : 0.0;

        public Brush StickDotBrush => IsXbox ? XboxStickDot : Ds4StickDot;
        public Brush TriggerBrush => IsXbox ? XboxTrigger : Ds4Trigger;

        public bool HasButtonPressed => _status?.LastState is { } s && s.Buttons != 0;
        public Brush ButtonBadgeBackground => HasButtonPressed ? (IsXbox ? BtnXboxOnBg : BtnDs4OnBg) : BtnOffBg;
        public Brush ButtonBadgeBorder => HasButtonPressed ? (IsXbox ? BtnXboxOnBorder : BtnDs4OnBorder) : BtnOffBorder;
        public Brush ButtonBadgeForeground => HasButtonPressed ? (IsXbox ? BtnXboxOnFg : BtnDs4OnFg) : BtnOffFg;

        public void Update(PulgappSlotStatus? status)
        {
            _status = status;
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(string.Empty));
        }

        private static SolidColorBrush CreateFrozenBrush(byte r, byte g, byte b)
        {
            var brush = new SolidColorBrush(Color.FromRgb(r, g, b));
            brush.Freeze();
            return brush;
        }
    }
}
