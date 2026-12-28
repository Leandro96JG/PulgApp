using System.Collections;
using System.Reflection;
using System.Runtime.InteropServices;

namespace Pulgapp.Server.App.Network;

public enum NetworkProfileKind
{
    Unknown = 0,
    Private = 1,
    Domain = 2,
    Public = 3,
}

public interface INetworkProfileDetector
{
    NetworkProfileKind DetectActiveProfile();
}

public static class NetworkProfileClassifier
{
    // Windows NLM_NETWORK_CATEGORY values
    public const int NlmCategoryPublic = 0x00;
    public const int NlmCategoryPrivate = 0x01;
    public const int NlmCategoryDomainAuthenticated = 0x02;

    public static NetworkProfileKind ClassifyCategories(IEnumerable<int> networkCategories)
    {
        ArgumentNullException.ThrowIfNull(networkCategories);

        var hasPrivate = false;
        var hasDomain = false;

        foreach (var category in networkCategories)
        {
            if (category == NlmCategoryPublic)
            {
                // Warn if any active connected network is Public because private-only firewall rules will block LAN traffic.
                return NetworkProfileKind.Public;
            }

            if (category == NlmCategoryPrivate)
            {
                hasPrivate = true;
            }
            else if (category == NlmCategoryDomainAuthenticated)
            {
                hasDomain = true;
            }
        }

        if (hasPrivate)
        {
            return NetworkProfileKind.Private;
        }

        if (hasDomain)
        {
            return NetworkProfileKind.Domain;
        }

        return NetworkProfileKind.Unknown;
    }
}

public sealed class WindowsNetworkProfileDetector : INetworkProfileDetector
{
    private static readonly Guid NetworkListManagerClsid = new("DCB00C01-570F-4A9B-8D69-199FDBA5723B");
    private const int NlmEnumNetworkConnected = 0x01;

    public NetworkProfileKind DetectActiveProfile()
    {
        object? manager = null;
        object? networks = null;

        try
        {
            var comType = Type.GetTypeFromCLSID(NetworkListManagerClsid, throwOnError: false);
            if (comType is null)
            {
                return NetworkProfileKind.Unknown;
            }

            manager = Activator.CreateInstance(comType);
            if (manager is null)
            {
                return NetworkProfileKind.Unknown;
            }

            networks = comType.InvokeMember(
                "GetNetworks",
                BindingFlags.InvokeMethod,
                binder: null,
                target: manager,
                args: [NlmEnumNetworkConnected]);

            if (networks is not IEnumerable enumerable)
            {
                return NetworkProfileKind.Unknown;
            }

            var categories = new List<int>();
            foreach (var network in enumerable)
            {
                if (network is null)
                {
                    continue;
                }

                try
                {
                    var rawCategory = network.GetType().InvokeMember(
                        "GetCategory",
                        BindingFlags.InvokeMethod,
                        binder: null,
                        target: network,
                        args: null);

                    if (rawCategory is not null)
                    {
                        categories.Add(Convert.ToInt32(rawCategory, System.Globalization.CultureInfo.InvariantCulture));
                    }
                }
                finally
                {
                    ReleaseComObjectIfNeeded(network);
                }
            }

            return NetworkProfileClassifier.ClassifyCategories(categories);
        }
        catch
        {
            return NetworkProfileKind.Unknown;
        }
        finally
        {
            ReleaseComObjectIfNeeded(networks);
            ReleaseComObjectIfNeeded(manager);
        }
    }

    private static void ReleaseComObjectIfNeeded(object? comObject)
    {
        if (comObject is not null && Marshal.IsComObject(comObject))
        {
            try
            {
                Marshal.ReleaseComObject(comObject);
            }
            catch
            {
                // Ignore COM cleanup failures during shutdown or transient state.
            }
        }
    }
}
