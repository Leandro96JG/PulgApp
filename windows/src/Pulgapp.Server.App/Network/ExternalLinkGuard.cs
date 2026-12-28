using System;
using System.Collections.Generic;

namespace Pulgapp.Server.App.Network;

/// <summary>
/// Strict compile-time allowlist for external URIs opened by the Windows host.
/// Prevents arbitrary command execution, HTTP downgrade, or host/path spoofing.
/// </summary>
public static class ExternalLinkGuard
{
    public const string ViGEmBusReleaseUrl = "https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0";
    public const string NetworkSettingsUri = "ms-settings:network-status";
    public const string SupportKoFiUrl = "https://ko-fi.com/lgprint";

    private static readonly HashSet<string> AllowedCanonicalUris = new(StringComparer.OrdinalIgnoreCase)
    {
        new Uri(ViGEmBusReleaseUrl, UriKind.Absolute).AbsoluteUri,
        new Uri(NetworkSettingsUri, UriKind.Absolute).AbsoluteUri,
        new Uri(SupportKoFiUrl, UriKind.Absolute).AbsoluteUri,
    };

    public static bool TryValidateAllowedUri(string? targetUri, out Uri? validatedUri)
    {
        validatedUri = null;
        if (string.IsNullOrWhiteSpace(targetUri))
        {
            return false;
        }

        var trimmed = targetUri.Trim();
        if (!Uri.TryCreate(trimmed, UriKind.Absolute, out var parsed))
        {
            return false;
        }

        if (!string.IsNullOrEmpty(parsed.UserInfo))
        {
            return false;
        }

        var isAllowedScheme =
            string.Equals(parsed.Scheme, Uri.UriSchemeHttps, StringComparison.OrdinalIgnoreCase) ||
            string.Equals(parsed.Scheme, "ms-settings", StringComparison.OrdinalIgnoreCase);

        if (!isAllowedScheme || !AllowedCanonicalUris.Contains(parsed.AbsoluteUri))
        {
            return false;
        }

        validatedUri = parsed;
        return true;
    }
}
