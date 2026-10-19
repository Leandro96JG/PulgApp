using System.Threading.Channels;
using Nefarius.ViGEm.Client;
using Nefarius.ViGEm.Client.Targets;
using Nefarius.ViGEm.Client.Targets.DualShock4;
using Nefarius.ViGEm.Client.Targets.Xbox360;
using Pulgapp.Server.Core;

namespace Pulgapp.Server.Infrastructure;

public sealed class X360VirtualControllerFactory : VirtualControllerFactory, IDisposable
{
    private readonly ViGEmClient _client = new();
    private bool _disposed;

    public VirtualController Create(ControllerKind kind)
    {
        ObjectDisposedException.ThrowIf(_disposed, this);
        return kind switch
        {
            ControllerKind.X360 => new X360VirtualController(_client.CreateXbox360Controller()),
            ControllerKind.Ds4 => new Ds4VirtualController(_client.CreateDualShock4Controller()),
            _ => throw new ArgumentOutOfRangeException(nameof(kind)),
        };
    }

    public void Dispose()
    {
        if (_disposed)
        {
            return;
        }

        _disposed = true;
        _client.Dispose();
    }
}

public sealed class Ds4VirtualController : VirtualController
{
    private readonly IDualShock4Controller _target;
    private readonly Channel<GamepadState> _states = Channel.CreateBounded<GamepadState>(new BoundedChannelOptions(1)
    {
        FullMode = BoundedChannelFullMode.DropOldest,
        SingleReader = true,
        SingleWriter = false,
    });
    private readonly IDisposable? _disposable;
    private Task? _worker;
    private bool _connected;

    public Ds4VirtualController(IDualShock4Controller target)
    {
        _target = target ?? throw new ArgumentNullException(nameof(target));
        _disposable = target as IDisposable;
        _target.AutoSubmitReport = false;
    }

    public ControllerKind Kind => ControllerKind.Ds4;
    public Action<byte, byte>? FeedbackReceived { get; set; }

    public void Connect()
    {
        if (_connected)
        {
            return;
        }

        _target.Connect();
#pragma warning disable CS0618
        _target.FeedbackReceived += OnFeedbackReceived;
#pragma warning restore CS0618
        _connected = true;
        _worker = Task.Run(ProcessStatesAsync);
        Apply(GamepadState.Neutral);
    }

    public void Apply(GamepadState state)
    {
        if (_connected)
        {
            _states.Writer.TryWrite(state);
        }
    }

    public void Neutralize() => Apply(GamepadState.Neutral);

    public void Disconnect()
    {
        if (!_connected)
        {
            return;
        }

#pragma warning disable CS0618
        _target.FeedbackReceived -= OnFeedbackReceived;
#pragma warning restore CS0618
        _states.Writer.TryWrite(GamepadState.Neutral);
        _states.Writer.TryComplete();
        _worker!.GetAwaiter().GetResult();
        _target.Disconnect();
        _disposable?.Dispose();
        _connected = false;
    }

#pragma warning disable CS0618
    private void OnFeedbackReceived(object sender, DualShock4FeedbackReceivedEventArgs e)
    {
        FeedbackReceived?.Invoke(e.LargeMotor, e.SmallMotor);
    }
#pragma warning restore CS0618

    private async Task ProcessStatesAsync()
    {
        await foreach (var state in _states.Reader.ReadAllAsync())
        {
            var report = Ds4ReportMapper.Map(state);
            _target.ResetReport();
            _target.SetButtonsFull((ushort)report.Buttons);
            _target.SetSpecialButtonsFull(report.PsButton ? (byte)1 : (byte)0);
            _target.SetDPadDirection(CreateDpadDirection(report.Dpad));
            _target.LeftTrigger = report.LeftTrigger;
            _target.RightTrigger = report.RightTrigger;
            _target.LeftThumbX = report.LeftX;
            _target.LeftThumbY = report.LeftY;
            _target.RightThumbX = report.RightX;
            _target.RightThumbY = report.RightY;
            _target.SubmitReport();
        }
    }

    private static readonly DualShock4DPadDirection DpadNorth = DualShock4DPadDirection.North;
    private static readonly DualShock4DPadDirection DpadNorthEast = DualShock4DPadDirection.Northeast;
    private static readonly DualShock4DPadDirection DpadEast = DualShock4DPadDirection.East;
    private static readonly DualShock4DPadDirection DpadSouthEast = DualShock4DPadDirection.Southeast;
    private static readonly DualShock4DPadDirection DpadSouth = DualShock4DPadDirection.South;
    private static readonly DualShock4DPadDirection DpadSouthWest = DualShock4DPadDirection.Southwest;
    private static readonly DualShock4DPadDirection DpadWest = DualShock4DPadDirection.West;
    private static readonly DualShock4DPadDirection DpadNorthWest = DualShock4DPadDirection.Northwest;
    private static readonly DualShock4DPadDirection DpadNone = DualShock4DPadDirection.None;

    private static DualShock4DPadDirection CreateDpadDirection(Ds4DpadDirection direction) => direction switch
    {
        Ds4DpadDirection.North => DpadNorth,
        Ds4DpadDirection.NorthEast => DpadNorthEast,
        Ds4DpadDirection.East => DpadEast,
        Ds4DpadDirection.SouthEast => DpadSouthEast,
        Ds4DpadDirection.South => DpadSouth,
        Ds4DpadDirection.SouthWest => DpadSouthWest,
        Ds4DpadDirection.West => DpadWest,
        Ds4DpadDirection.NorthWest => DpadNorthWest,
        _ => DpadNone,
    };
}

public sealed class X360VirtualController : VirtualController
{
    private readonly IXbox360Controller _target;
    private readonly Channel<GamepadState> _states = Channel.CreateBounded<GamepadState>(new BoundedChannelOptions(1)
    {
        FullMode = BoundedChannelFullMode.DropOldest,
        SingleReader = true,
        SingleWriter = false,
    });
    private readonly IDisposable? _disposable;
    private Task? _worker;
    private bool _connected;

    public X360VirtualController(IXbox360Controller target)
    {
        _target = target ?? throw new ArgumentNullException(nameof(target));
        _disposable = target as IDisposable;
        _target.AutoSubmitReport = false;
    }

    public ControllerKind Kind => ControllerKind.X360;
    public Action<byte, byte>? FeedbackReceived { get; set; }

    public void Connect()
    {
        if (_connected)
        {
            return;
        }

        _target.Connect();
        _target.FeedbackReceived += OnFeedbackReceived;
        _connected = true;
        _worker = Task.Run(ProcessStatesAsync);
        Apply(GamepadState.Neutral);
    }

    public void Apply(GamepadState state)
    {
        if (_connected)
        {
            _states.Writer.TryWrite(state);
        }
    }

    public void Neutralize() => Apply(GamepadState.Neutral);

    public void Disconnect()
    {
        if (!_connected)
        {
            return;
        }

        _target.FeedbackReceived -= OnFeedbackReceived;
        _states.Writer.TryWrite(GamepadState.Neutral);
        _states.Writer.TryComplete();
        _worker!.GetAwaiter().GetResult();
        _target.Disconnect();
        _disposable?.Dispose();
        _connected = false;
    }

    private void OnFeedbackReceived(object sender, Xbox360FeedbackReceivedEventArgs e)
    {
        FeedbackReceived?.Invoke(e.LargeMotor, e.SmallMotor);
    }

    private async Task ProcessStatesAsync()
    {
        await foreach (var state in _states.Reader.ReadAllAsync())
        {
            var report = X360ReportMapper.Map(state);
            _target.ResetReport();
            _target.SetButtonsFull((ushort)report.Buttons);
            _target.LeftTrigger = report.LeftTrigger;
            _target.RightTrigger = report.RightTrigger;
            _target.LeftThumbX = report.LeftX;
            _target.LeftThumbY = report.LeftY;
            _target.RightThumbX = report.RightX;
            _target.RightThumbY = report.RightY;
            _target.SubmitReport();
        }
    }
}
