using System.IO;
using System.Text.Json;
using Pulgapp.Server.App.Localization;

namespace Pulgapp.Server.App.Settings;

public static class SettingsManager
{
    public const string ProductFolderName = "PadLink";
    public const string LegacyFolderName = "Pulgapp";
    public const string SettingsFileName = "settings.json";

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        WriteIndented = true,
    };

    private static string DefaultLocalAppDataPath =>
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);

    public static string GetSettingsFilePath(string? localAppDataPath = null) =>
        Path.Combine(localAppDataPath ?? DefaultLocalAppDataPath, ProductFolderName, SettingsFileName);

    public static string GetLegacySettingsFilePath(string? localAppDataPath = null) =>
        Path.Combine(localAppDataPath ?? DefaultLocalAppDataPath, LegacyFolderName, SettingsFileName);

    public static AppSettings Load() => Load(DefaultLocalAppDataPath);

    public static AppSettings Load(string localAppDataPath)
    {
        var currentPath = GetSettingsFilePath(localAppDataPath);
        var legacyPath = GetLegacySettingsFilePath(localAppDataPath);

        try
        {
            if (File.Exists(currentPath))
            {
                var settings = ReadSettingsFile(currentPath);
                if (settings is not null)
                {
                    return settings;
                }
            }
            else if (File.Exists(legacyPath))
            {
                var migrated = ReadSettingsFile(legacyPath);
                if (migrated is not null)
                {
                    // Silent one-time migration preserving the legacy file untouched.
                    Save(migrated, localAppDataPath);
                    return migrated;
                }
            }
        }
        catch
        {
            // Recover safely to defaults if settings file is corrupted or unreadable.
        }

        return new AppSettings();
    }

    public static void Save(AppSettings settings) => Save(settings, DefaultLocalAppDataPath);

    public static void Save(AppSettings settings, string localAppDataPath)
    {
        ArgumentNullException.ThrowIfNull(settings);

        try
        {
            settings.Language = LocalizationService.NormalizeLanguageSetting(settings.Language);
            var settingsPath = GetSettingsFilePath(localAppDataPath);
            var directory = Path.GetDirectoryName(settingsPath);
            if (!string.IsNullOrEmpty(directory))
            {
                Directory.CreateDirectory(directory);
            }

            var json = JsonSerializer.Serialize(settings, JsonOptions);
            var tempPath = $"{settingsPath}.{Guid.NewGuid():N}.tmp";
            try
            {
                File.WriteAllText(tempPath, json);
                File.Move(tempPath, settingsPath, overwrite: true);
            }
            finally
            {
                if (File.Exists(tempPath))
                {
                    try
                    {
                        File.Delete(tempPath);
                    }
                    catch
                    {
                        // Ignore cleanup failure for temporary file.
                    }
                }
            }
        }
        catch
        {
            // Do not crash if settings write fails (e.g. disk full or read-only).
        }
    }

    private static AppSettings? ReadSettingsFile(string filePath)
    {
        var json = File.ReadAllText(filePath);
        var settings = JsonSerializer.Deserialize<AppSettings>(json, JsonOptions);
        if (settings is null)
        {
            return null;
        }

        settings.Language = LocalizationService.NormalizeLanguageSetting(settings.Language);
        return settings;
    }
}
