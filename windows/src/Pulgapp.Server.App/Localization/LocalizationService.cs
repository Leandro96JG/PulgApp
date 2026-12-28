using System.Globalization;
using System.Windows;

namespace Pulgapp.Server.App.Localization;

public static class LocalizationService
{
    public const string Auto = "auto";
    public const string English = "en";
    public const string Spanish = "es";

    private const string DictionaryPrefix = "Localization/Strings.";

    public static string CurrentSetting { get; private set; } = Auto;
    public static string CurrentLanguage { get; private set; } = ResolveEffectiveLanguage(Auto);

    public static event Action<string>? LanguageChanged;

    public static string NormalizeLanguageSetting(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
        {
            return Auto;
        }

        var normalized = value.Trim().ToLowerInvariant();
        return normalized switch
        {
            Spanish => Spanish,
            English => English,
            Auto => Auto,
            _ => Auto,
        };
    }

    public static string ResolveEffectiveLanguage(string? setting, CultureInfo? uiCulture = null)
    {
        var normalized = NormalizeLanguageSetting(setting);
        if (normalized is Spanish or English)
        {
            return normalized;
        }

        var culture = uiCulture ?? CultureInfo.CurrentUICulture;
        if (string.Equals(culture.TwoLetterISOLanguageName, Spanish, StringComparison.OrdinalIgnoreCase) ||
            culture.Name.StartsWith("es-", StringComparison.OrdinalIgnoreCase))
        {
            return Spanish;
        }

        return English;
    }

    public static void ApplyLanguage(string? setting, CultureInfo? uiCulture = null)
    {
        var normalized = NormalizeLanguageSetting(setting);
        var effective = ResolveEffectiveLanguage(normalized, uiCulture);

        CurrentSetting = normalized;
        CurrentLanguage = effective;

        if (System.Windows.Application.Current is { } app)
        {
            var dictionaries = app.Resources.MergedDictionaries;
            for (var i = dictionaries.Count - 1; i >= 0; i--)
            {
                var source = dictionaries[i].Source?.OriginalString;
                if (source is not null && source.Contains(DictionaryPrefix, StringComparison.OrdinalIgnoreCase))
                {
                    dictionaries.RemoveAt(i);
                }
            }

            dictionaries.Add(new ResourceDictionary
            {
                Source = new Uri($"pack://application:,,,/PadLink;component/Localization/Strings.{effective}.xaml", UriKind.Absolute),
            });
        }

        LanguageChanged?.Invoke(effective);
    }

    public static string GetString(string key, string? fallback = null)
    {
        if (System.Windows.Application.Current?.TryFindResource(key) is string resourceValue)
        {
            return resourceValue;
        }

        return fallback ?? key;
    }

    public static string Format(string key, params object[] args)
    {
        var template = GetString(key);
        var culture = CultureInfo.GetCultureInfo(CurrentLanguage == Spanish ? "es-ES" : "en-US");
        return string.Format(culture, template, args);
    }
}
