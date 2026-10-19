using System.Buffers.Binary;
using System.Net;
using System.Net.Http;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using Microsoft.AspNetCore.WebUtilities;
using Pulgapp.Server.Core;
using Pulgapp.Server.Infrastructure;

namespace Pulgapp.Server.IntegrationTests;

public sealed class PulgappServerTests
{
    [Fact]
    public async Task HealthHelloPingAndUdpInputUseTheConfiguredProtocol()
    {
        var factory = new FakeControllerFactory();
        await using var server = new PulgappServer(
            new PulgappServerOptions(FindAvailablePort(), 0, "482913", "Test Server", Guid.Parse("65fd878c-6001-45ee-b20d-24e471e4fa5b")),
            new SessionCoordinator(factory, TimeProvider.System));
        await server.StartAsync();
        var port = GetTcpPort(server);
        using var http = new HttpClient();
        Assert.Equal("{\"status\":\"ok\"}", await http.GetStringAsync($"http://127.0.0.1:{port}/health"));

        using var socket = new ClientWebSocket();
        await socket.ConnectAsync(new Uri($"ws://127.0.0.1:{port}/control"), CancellationToken.None);
        await SendJsonAsync(socket, new
        {
            v = 1,
            type = "hello",
            clientId = "263b2310-4e1a-48df-8836-c5600ac77719",
            clientName = "Test Phone",
            appVersion = "0.1.0",
            pin = "482913",
            capabilities = new[] { "udp_input_v1" },
        });
        using var welcome = await ReceiveJsonAsync(socket);
        Assert.Equal("welcome", welcome.RootElement.GetProperty("type").GetString());
        Assert.Equal(1, welcome.RootElement.GetProperty("slot").GetInt32());
        Assert.Equal("x360", welcome.RootElement.GetProperty("controllerType").GetString());

        await SendJsonAsync(socket, new { v = 1, type = "ping", id = 42, clientTimeUs = "123456789" });
        using var pong = await ReceiveJsonAsync(socket);
        Assert.Equal("pong", pong.RootElement.GetProperty("type").GetString());
        Assert.Equal(42U, pong.RootElement.GetProperty("id").GetUInt32());

        var sessionId = Convert.ToUInt64(welcome.RootElement.GetProperty("sessionId").GetString(), 16);
        var token = WebEncoders.Base64UrlDecode(welcome.RootElement.GetProperty("udpToken").GetString()!);
        using var udp = new UdpClient();
        await udp.SendAsync(CreateDatagram(sessionId, token, 7), new IPEndPoint(IPAddress.Loopback, server.UdpPort));
        using var inputReady = await ReceiveJsonAsync(socket);
        Assert.Equal("input_ready", inputReady.RootElement.GetProperty("type").GetString());
        Assert.Equal(7U, inputReady.RootElement.GetProperty("sequence").GetUInt32());
        using var inputStatus = await ReceiveJsonAsync(socket);
        Assert.Equal("ready", inputStatus.RootElement.GetProperty("state").GetString());
        Assert.True(SpinWait.SpinUntil(() => factory.Controller.AppliedStates.Any(state => state.Buttons == 1), TimeSpan.FromSeconds(2)));
        Assert.Equal((ushort)65535, factory.Controller.AppliedStates.Last().RightTrigger);

        using var timedOut = await ReceiveJsonAsync(socket);
        Assert.Equal("timed_out", timedOut.RootElement.GetProperty("state").GetString());
        await udp.SendAsync(CreateDatagram(sessionId, token, 8), new IPEndPoint(IPAddress.Loopback, server.UdpPort));
        using var restored = await ReceiveJsonAsync(socket);
        Assert.Equal("restored", restored.RootElement.GetProperty("state").GetString());
    }

    [Fact]
    public async Task InvalidPinDoesNotCreateATarget()
    {
        var factory = new FakeControllerFactory();
        await using var server = new PulgappServer(new PulgappServerOptions(FindAvailablePort(), 0, "482913"), new SessionCoordinator(factory, TimeProvider.System));
        await server.StartAsync();
        using var socket = new ClientWebSocket();
        await socket.ConnectAsync(new Uri($"ws://127.0.0.1:{GetTcpPort(server)}/control"), CancellationToken.None);
        await SendJsonAsync(socket, new { v = 1, type = "hello", clientId = Guid.NewGuid(), clientName = "Test", appVersion = "1", pin = "000000", capabilities = new[] { "udp_input_v1" } });
        using var error = await ReceiveJsonAsync(socket);
        Assert.Equal("invalid_pin", error.RootElement.GetProperty("code").GetString());
        Assert.Equal(0, factory.CreateCount);
    }

    [Fact]
    public async Task DashboardStatusTracksEightTypedSlotsAndSelectiveAdministrativeActions()
    {
        var factory = new FakeControllerFactory();
        await using var server = new PulgappServer(
            new PulgappServerOptions(FindAvailablePort(), 0, "482913"),
            new SessionCoordinator(factory, TimeProvider.System));
        await server.StartAsync();

        var initial = await server.GetStatusAsync();
        Assert.True(initial.IsRunning);
        Assert.Equal("482913", initial.Pin);
        Assert.Equal(Enumerable.Range(1, 8), initial.Slots.Select(slot => slot.Slot));
        Assert.Equal(["Xbox 360", "Xbox 360", "Xbox 360", "Xbox 360", "DualShock 4", "DualShock 4", "DualShock 4", "DualShock 4"], initial.Slots.Select(slot => slot.ControllerType));
        Assert.All(initial.Slots, slot =>
        {
            Assert.Equal(LobbySlotState.Free, slot.State);
            Assert.Equal("Available", slot.ConnectionState);
            Assert.Equal("No client connected", slot.ClientName);
            Assert.Equal("-", slot.SourceIpAddress);
            Assert.Equal("Not reported", slot.XInputUserIndex);
            Assert.False(slot.CanKick);
        });

        var sockets = new List<ClientWebSocket>();
        var welcomes = new List<JsonDocument>();
        using var udp = new UdpClient();
        try
        {
            for (var slot = 1; slot <= 8; slot++)
            {
                var socket = new ClientWebSocket();
                await socket.ConnectAsync(new Uri($"ws://127.0.0.1:{GetTcpPort(server)}/control"), CancellationToken.None);
                await SendJsonAsync(socket, new { v = 1, type = "hello", clientId = Guid.NewGuid(), clientName = $"Dashboard Phone {slot}", appVersion = "1", pin = "482913", capabilities = new[] { "udp_input_v1" } });
                var welcome = await ReceiveJsonAsync(socket);
                var sessionId = Convert.ToUInt64(welcome.RootElement.GetProperty("sessionId").GetString(), 16);
                var token = WebEncoders.Base64UrlDecode(welcome.RootElement.GetProperty("udpToken").GetString()!);
                await udp.SendAsync(CreateDatagram(sessionId, token, (uint)slot), new IPEndPoint(IPAddress.Loopback, server.UdpPort));
                using var inputReady = await ReceiveJsonAsync(socket);
                using var inputStatus = await ReceiveJsonAsync(socket);
                sockets.Add(socket);
                welcomes.Add(welcome);
            }

            var connected = await server.GetStatusAsync();
            Assert.Equal(Enumerable.Range(1, 8), connected.Slots.Select(slot => slot.Slot));
            Assert.All(connected.Slots, slot =>
            {
                Assert.Equal(slot.Slot <= 4 ? "Xbox 360" : "DualShock 4", slot.ControllerType);
                Assert.Equal("Input ready", slot.ConnectionState);
                Assert.StartsWith("Dashboard Phone ", slot.ClientName);
                Assert.Equal("127.0.0.1", slot.SourceIpAddress);
                Assert.NotNull(slot.LastInputAge);
                Assert.True(slot.PacketRate >= 0);
                Assert.True(slot.CanKick);
            });

            Assert.True(await server.KickAsync(2));
            Assert.False(await server.KickAsync(2));
            var afterKick = await server.GetStatusAsync();
            Assert.Equal(LobbySlotState.Free, afterKick.Slots[1].State);
            Assert.Equal("Available", afterKick.Slots[1].ConnectionState);
            Assert.All(afterKick.Slots.Where(slot => slot.Slot != 2), slot => Assert.Equal(LobbySlotState.Active, slot.State));

            sockets[0].Dispose();
            var reserved = await WaitForSlotStateAsync(server, 1, LobbySlotState.Reserved);
            Assert.Equal("Reserved (lease)", reserved.ConnectionState);
            Assert.Equal("Reserved client", reserved.ClientName);
            Assert.Equal("-", reserved.SourceIpAddress);
            Assert.Null(reserved.LastInputAge);
            Assert.Equal(0, reserved.PacketRate);
            Assert.True(reserved.CanKick);
            Assert.True(await server.KickAsync(1));

            var regeneratedPin = await server.RegeneratePinAsync();
            Assert.Matches("^[0-9]{6}$", regeneratedPin);
        }
        finally
        {
            foreach (var welcome in welcomes)
            {
                welcome.Dispose();
            }

            foreach (var socket in sockets)
            {
                socket.Dispose();
            }
        }
    }

    [Fact]
    public async Task Eight_clients_get_fixed_type_slots_and_ninth_is_full()
    {
        var factory = new FakeControllerFactory();
        await using var server = new PulgappServer(new PulgappServerOptions(FindAvailablePort(), 0, "482913"), new SessionCoordinator(factory, TimeProvider.System));
        await server.StartAsync();
        var port = GetTcpPort(server);
        var sockets = new List<ClientWebSocket>();
        var welcomes = new List<JsonDocument>();
        try
        {
            for (var slot = 1; slot <= 8; slot++)
            {
                var socket = new ClientWebSocket();
                await socket.ConnectAsync(new Uri($"ws://127.0.0.1:{port}/control"), CancellationToken.None);
                await SendJsonAsync(socket, Hello($"00000000-0000-0000-0000-00000000000{slot}"));
                var welcome = await ReceiveJsonAsync(socket);
                Assert.Equal(slot, welcome.RootElement.GetProperty("slot").GetInt32());
                sockets.Add(socket);
                welcomes.Add(welcome);
            }

            using var ninth = new ClientWebSocket();
            await ninth.ConnectAsync(new Uri($"ws://127.0.0.1:{port}/control"), CancellationToken.None);
            await SendJsonAsync(ninth, Hello("00000000-0000-0000-0000-000000000009"));
            using var full = await ReceiveJsonAsync(ninth);
            Assert.Equal("server_full", full.RootElement.GetProperty("code").GetString());

            Assert.Equal(8, factory.CreateCount);
            Assert.Equal([ControllerKind.X360, ControllerKind.X360, ControllerKind.X360, ControllerKind.X360, ControllerKind.Ds4, ControllerKind.Ds4, ControllerKind.Ds4, ControllerKind.Ds4], factory.Controllers.Select(controller => controller.Kind));
        }
        finally
        {
            foreach (var welcome in welcomes)
            {
                welcome.Dispose();
            }

            foreach (var socket in sockets)
            {
                socket.Dispose();
            }
        }
    }

    private static object Hello(string clientId) => new { v = 1, type = "hello", clientId, clientName = "Test Phone", appVersion = "1", pin = "482913", capabilities = new[] { "udp_input_v1" } };

    private static int GetTcpPort(PulgappServer server)
    {
        var property = typeof(PulgappServer).GetField("_options", System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Instance)!;
        return ((PulgappServerOptions)property.GetValue(server)!).TcpPort;
    }

    private static int FindAvailablePort()
    {
        using var listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start();
        return ((IPEndPoint)listener.LocalEndpoint).Port;
    }

    private static async Task<PulgappSlotStatus> WaitForSlotStateAsync(PulgappServer server, int slotNumber, LobbySlotState expectedState)
    {
        for (var attempt = 0; attempt < 50; attempt++)
        {
            var slot = (await server.GetStatusAsync()).Slots.Single(slot => slot.Slot == slotNumber);
            if (slot.State == expectedState)
            {
                return slot;
            }

            await Task.Delay(20);
        }

        var finalStatus = (await server.GetStatusAsync()).Slots.Single(slot => slot.Slot == slotNumber);
        Assert.Equal(expectedState, finalStatus.State);
        return finalStatus;
    }

    private static async Task SendJsonAsync(ClientWebSocket socket, object value)
    {
        var bytes = JsonSerializer.SerializeToUtf8Bytes(value);
        await socket.SendAsync(bytes, WebSocketMessageType.Text, true, CancellationToken.None);
    }

    private static async Task<JsonDocument> ReceiveJsonAsync(ClientWebSocket socket)
    {
        var bytes = new byte[4096];
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(5));
        var result = await socket.ReceiveAsync(bytes, timeout.Token);
        return JsonDocument.Parse(bytes.AsMemory(0, result.Count));
    }

    private static byte[] CreateDatagram(ulong sessionId, byte[] token, uint sequence)
    {
        var datagram = new byte[60];
        Encoding.ASCII.GetBytes("PULG", datagram);
        datagram[4] = 1;
        datagram[5] = 1;
        BinaryPrimitives.WriteUInt64LittleEndian(datagram.AsSpan(8), sessionId);
        token.CopyTo(datagram, 16);
        BinaryPrimitives.WriteUInt32LittleEndian(datagram.AsSpan(32), sequence);
        BinaryPrimitives.WriteUInt32LittleEndian(datagram.AsSpan(44), 1);
        BinaryPrimitives.WriteUInt16LittleEndian(datagram.AsSpan(58), ushort.MaxValue);
        return datagram;
    }

    private sealed class FakeControllerFactory : VirtualControllerFactory
    {
        public List<FakeController> Controllers { get; } = [];

        public FakeController Controller => Controllers[0];

        public int CreateCount { get; private set; }

        public VirtualController Create(ControllerKind kind)
        {
            CreateCount++;
            var controller = new FakeController(kind);
            Controllers.Add(controller);
            return controller;
        }
    }

    private sealed class FakeController(ControllerKind kind) : VirtualController
    {
        public List<GamepadState> AppliedStates { get; } = [];

        public ControllerKind Kind { get; } = kind;

        public void Connect() { }

        public void Apply(GamepadState state) => AppliedStates.Add(state);

        public void Neutralize() => AppliedStates.Add(GamepadState.Neutral);

        public void Disconnect() { }

        public Action<byte, byte>? FeedbackReceived { get; set; }
    }

    [Fact]
    public async Task RumbleFeedbackIsForwardedOverWebSocketWhenOffered()
    {
        var factory = new FakeControllerFactory();
        await using var server = new PulgappServer(new PulgappServerOptions(FindAvailablePort(), 0, "482913"), new SessionCoordinator(factory, TimeProvider.System));
        await server.StartAsync();

        using var socket = new ClientWebSocket();
        await socket.ConnectAsync(new Uri($"ws://127.0.0.1:{GetTcpPort(server)}/control"), CancellationToken.None);
        await SendJsonAsync(socket, new
        {
            v = 1,
            type = "hello",
            clientId = Guid.NewGuid(),
            clientName = "Rumble Phone",
            appVersion = "0.1.0",
            pin = "482913",
            capabilities = new[] { "udp_input_v1", "rumble_v1" },
        });

        using var welcome = await ReceiveJsonAsync(socket);
        Assert.Equal("welcome", welcome.RootElement.GetProperty("type").GetString());

        Assert.NotNull(factory.Controller.FeedbackReceived);
        factory.Controller.FeedbackReceived(180, 64);

        using var rumble = await ReceiveJsonAsync(socket);
        Assert.Equal("rumble", rumble.RootElement.GetProperty("type").GetString());
        Assert.Equal(180, rumble.RootElement.GetProperty("lowFrequency").GetByte());
        Assert.Equal(64, rumble.RootElement.GetProperty("highFrequency").GetByte());
    }

    [Fact]
    public async Task PingSlotSendsRumblePulseToSlotAndReturnsFalseForInactiveSlot()
    {
        var factory = new FakeControllerFactory();
        await using var server = new PulgappServer(new PulgappServerOptions(FindAvailablePort(), 0, "482913"), new SessionCoordinator(factory, TimeProvider.System));
        await server.StartAsync();

        // Slot 1 is not yet connected
        Assert.False(await server.PingSlotAsync(1));

        using var socket = new ClientWebSocket();
        await socket.ConnectAsync(new Uri($"ws://127.0.0.1:{GetTcpPort(server)}/control"), CancellationToken.None);
        await SendJsonAsync(socket, new
        {
            v = 1,
            type = "hello",
            clientId = Guid.NewGuid(),
            clientName = "Ping Phone",
            appVersion = "0.1.0",
            pin = "482913",
            capabilities = new[] { "udp_input_v1", "rumble_v1" },
        });

        using var welcome = await ReceiveJsonAsync(socket);
        Assert.Equal("welcome", welcome.RootElement.GetProperty("type").GetString());
        var slot = welcome.RootElement.GetProperty("slot").GetInt32();
        Assert.Equal(1, slot);

        // Ping slot 1
        Assert.True(await server.PingSlotAsync(1));

        // Slot 2 is still free
        Assert.False(await server.PingSlotAsync(2));

        // First rumble message: activation pulse
        using var rumbleOn = await ReceiveJsonAsync(socket);
        Assert.Equal("rumble", rumbleOn.RootElement.GetProperty("type").GetString());
        Assert.Equal(220, rumbleOn.RootElement.GetProperty("lowFrequency").GetByte());
        Assert.Equal(220, rumbleOn.RootElement.GetProperty("highFrequency").GetByte());

        // Second rumble message: shut off after 150ms
        using var rumbleOff = await ReceiveJsonAsync(socket);
        Assert.Equal("rumble", rumbleOff.RootElement.GetProperty("type").GetString());
        Assert.Equal(0, rumbleOff.RootElement.GetProperty("lowFrequency").GetByte());
        Assert.Equal(0, rumbleOff.RootElement.GetProperty("highFrequency").GetByte());
    }
}
