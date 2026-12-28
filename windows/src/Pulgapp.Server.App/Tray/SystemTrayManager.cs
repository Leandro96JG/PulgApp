using System.Drawing;
using System.Windows.Forms;
using Pulgapp.Server.App.Localization;

namespace Pulgapp.Server.App.Tray;

public sealed class SystemTrayManager : IDisposable
{
    private readonly NotifyIcon _notifyIcon;
    private readonly ToolStripMenuItem _openMenuItem;
    private readonly ToolStripMenuItem _statusMenuItem;
    private readonly ToolStripMenuItem _exitMenuItem;
    private readonly Font _boldMenuFont;
    private readonly Icon? _onlineIcon;
    private readonly Icon? _offlineIcon;
    private readonly Icon? _fallbackOwnedIcon;
    private bool _isOnline;
    private int _activePlayers;
    private bool _disposed;

    public SystemTrayManager(Action onOpenRequested, Action onExitRequested)
    {
        _boldMenuFont = new Font(Control.DefaultFont, System.Drawing.FontStyle.Bold);

        var contextMenu = new ContextMenuStrip();

        _openMenuItem = new ToolStripMenuItem(string.Empty, null, (_, _) => onOpenRequested())
        {
            Font = _boldMenuFont,
        };
        contextMenu.Items.Add(_openMenuItem);

        contextMenu.Items.Add(new ToolStripSeparator());

        _statusMenuItem = new ToolStripMenuItem(string.Empty)
        {
            Enabled = false,
        };
        contextMenu.Items.Add(_statusMenuItem);

        contextMenu.Items.Add(new ToolStripSeparator());

        _exitMenuItem = new ToolStripMenuItem(string.Empty, null, (_, _) => onExitRequested());
        contextMenu.Items.Add(_exitMenuItem);

        _onlineIcon = TryLoadEmbeddedIcon("Resources/PadLinkTrayOnline.ico");
        _offlineIcon = TryLoadEmbeddedIcon("Resources/PadLinkTrayOffline.ico");

        if (_offlineIcon is null)
        {
            _fallbackOwnedIcon = TryExtractProcessIcon();
        }

        _notifyIcon = new NotifyIcon
        {
            Text = "PadLink",
            Icon = _offlineIcon ?? _onlineIcon ?? _fallbackOwnedIcon ?? SystemIcons.Application,
            ContextMenuStrip = contextMenu,
            Visible = true,
        };

        _notifyIcon.DoubleClick += (_, _) => onOpenRequested();

        RefreshLocalizedText();
    }

    public void UpdateStatus(bool isOnline, int activePlayers)
    {
        if (_disposed)
        {
            return;
        }

        if (_isOnline == isOnline && _activePlayers == activePlayers)
        {
            return;
        }

        _isOnline = isOnline;
        _activePlayers = activePlayers;
        ApplyStatusVisuals();
    }

    public void RefreshLocalizedText()
    {
        if (_disposed)
        {
            return;
        }

        _openMenuItem.Text = LocalizationService.GetString("Str_TrayOpen", "Open PadLink");
        _exitMenuItem.Text = LocalizationService.GetString("Str_TrayExit", "Exit");
        ApplyStatusVisuals();
    }

    public void ShowNotification(string title, string message)
    {
        if (_disposed)
        {
            return;
        }

        _notifyIcon.ShowBalloonTip(2500, title, message, ToolTipIcon.Info);
    }

    private void ApplyStatusVisuals()
    {
        var stateText = _isOnline
            ? LocalizationService.Format("Str_TrayStatusRunning", _activePlayers)
            : LocalizationService.GetString("Str_TrayStatusStopped", "Stopped");

        _statusMenuItem.Text = LocalizationService.Format("Str_TrayStatusPrefix", stateText);

        var tooltip = LocalizationService.Format("Str_TrayTooltip", stateText);
        if (tooltip.Length > 63)
        {
            tooltip = tooltip[..63];
        }

        _notifyIcon.Text = tooltip;

        var targetIcon = _isOnline
            ? (_onlineIcon ?? _offlineIcon ?? _fallbackOwnedIcon ?? SystemIcons.Application)
            : (_offlineIcon ?? _onlineIcon ?? _fallbackOwnedIcon ?? SystemIcons.Application);

        if (!ReferenceEquals(_notifyIcon.Icon, targetIcon))
        {
            _notifyIcon.Icon = targetIcon;
        }
    }

    private static Icon? TryLoadEmbeddedIcon(string relativeResourcePath)
    {
        try
        {
            var uri = new Uri($"pack://application:,,,/PadLink;component/{relativeResourcePath}", UriKind.Absolute);
            var streamInfo = System.Windows.Application.GetResourceStream(uri);
            if (streamInfo?.Stream is null)
            {
                return null;
            }

            using var stream = streamInfo.Stream;
            return new Icon(stream);
        }
        catch
        {
            return null;
        }
    }

    private static Icon? TryExtractProcessIcon()
    {
        try
        {
            if (!string.IsNullOrEmpty(Environment.ProcessPath))
            {
                return Icon.ExtractAssociatedIcon(Environment.ProcessPath);
            }
        }
        catch
        {
            // Fall back to system icon.
        }

        return null;
    }

    public void Dispose()
    {
        if (_disposed)
        {
            return;
        }

        _disposed = true;
        _notifyIcon.Visible = false;
        _notifyIcon.ContextMenuStrip?.Dispose();
        _notifyIcon.Dispose();
        _onlineIcon?.Dispose();
        _offlineIcon?.Dispose();
        _fallbackOwnedIcon?.Dispose();
        _boldMenuFont.Dispose();
    }
}
