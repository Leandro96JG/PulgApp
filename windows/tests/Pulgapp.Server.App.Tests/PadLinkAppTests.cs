using System.Globalization;
using System.IO;
using Pulgapp.Server.App.Localization;
using Pulgapp.Server.App.Network;
using Pulgapp.Server.App.Settings;

namespace Pulgapp.Server.App.Tests;

public sealed class PadLinkAppTests
{
    [Fact]
    public void SettingsManager_MigratesLegacyPulgappSettingsOnceAndLeavesLegacyFile()
    {
        var tempRoot = CreateTempDirectory();
        try
        {
            var legacyPath = SettingsManager.GetLegacySettingsFilePath(tempRoot);
            var newPath = SettingsManager.GetSettingsFilePath(tempRoot);
            Directory.CreateDirectory(Path.GetDirectoryName(legacyPath)!);
            File.WriteAllText(
                legacyPath,
                """
                {
                  "StartWithWindows": true,
                  "StartMinimized": false,
                  "MinimizeToTrayOnClose": false,
                  "AutoStartServer": true
                }
                """);

            var loaded = SettingsManager.Load(tempRoot);

            Assert.True(loaded.StartWithWindows);
            Assert.False(loaded.StartMinimized);
            Assert.False(loaded.MinimizeToTrayOnClose);
            Assert.True(loaded.AutoStartServer);
            Assert.Equal("auto", loaded.Language);
            Assert.True(File.Exists(newPath));
            Assert.True(File.Exists(legacyPath));
        }
        finally
        {
            Directory.Delete(tempRoot, recursive: true);
        }
    }

    [Fact]
    public void SettingsManager_PrefersNewPadLinkFileOverLegacyFile()
    {
        var tempRoot = CreateTempDirectory();
        try
        {
            var legacyPath = SettingsManager.GetLegacySettingsFilePath(tempRoot);
            var newPath = SettingsManager.GetSettingsFilePath(tempRoot);
            Directory.CreateDirectory(Path.GetDirectoryName(legacyPath)!);
            Directory.CreateDirectory(Path.GetDirectoryName(newPath)!);

            File.WriteAllText(legacyPath, """{ "AutoStartServer": true, "Language": "es" }""");
            File.WriteAllText(newPath, """{ "AutoStartServer": false, "Language": "en" }""");

            var loaded = SettingsManager.Load(tempRoot);

            Assert.False(loaded.AutoStartServer);
            Assert.Equal("en", loaded.Language);
        }
        finally
        {
            Directory.Delete(tempRoot, recursive: true);
        }
    }

    [Theory]
    [InlineData("auto", "auto")]
    [InlineData("ES", "es")]
    [InlineData("  en  ", "en")]
    [InlineData("fr", "auto")]
    [InlineData("", "auto")]
    public void SettingsManager_SavesAndNormalizesLanguage(string input, string expected)
    {
        var tempRoot = CreateTempDirectory();
        try
        {
            var settings = new AppSettings
            {
                StartWithWindows = false,
                StartMinimized = true,
                MinimizeToTrayOnClose = true,
                AutoStartServer = true,
                Language = input,
            };

            SettingsManager.Save(settings, tempRoot);
            var reloaded = SettingsManager.Load(tempRoot);

            Assert.Equal(expected, reloaded.Language);
            Assert.True(reloaded.AutoStartServer);
        }
        finally
        {
            Directory.Delete(tempRoot, recursive: true);
        }
    }

    [Fact]
    public void SettingsManager_RecoversDefaultsOnCorruptJson()
    {
        var tempRoot = CreateTempDirectory();
        try
        {
            var newPath = SettingsManager.GetSettingsFilePath(tempRoot);
            Directory.CreateDirectory(Path.GetDirectoryName(newPath)!);
            File.WriteAllText(newPath, "{ invalid json");

            var loaded = SettingsManager.Load(tempRoot);

            Assert.False(loaded.StartWithWindows);
            Assert.True(loaded.StartMinimized);
            Assert.True(loaded.MinimizeToTrayOnClose);
            Assert.False(loaded.AutoStartServer);
            Assert.Equal("auto", loaded.Language);
        }
        finally
        {
            Directory.Delete(tempRoot, recursive: true);
        }
    }

    [Theory]
    [InlineData("auto", "es-ES", "es")]
    [InlineData("auto", "es-MX", "es")]
    [InlineData("auto", "en-US", "en")]
    [InlineData("auto", "fr-FR", "en")]
    [InlineData("es", "en-US", "es")]
    [InlineData("en", "es-ES", "en")]
    [InlineData("invalid", "es-AR", "es")]
    [InlineData(null, "en-GB", "en")]
    public void LocalizationService_ResolvesEffectiveLanguage(string? setting, string cultureName, string expected)
    {
        var actual = LocalizationService.ResolveEffectiveLanguage(setting, CultureInfo.GetCultureInfo(cultureName));
        Assert.Equal(expected, actual);
    }

    [Fact]
    public void NetworkProfileClassifier_ClassifiesCategoriesStrictly()
    {
        Assert.Equal(NetworkProfileKind.Unknown, NetworkProfileClassifier.ClassifyCategories([]));
        Assert.Equal(NetworkProfileKind.Unknown, NetworkProfileClassifier.ClassifyCategories([99]));
        Assert.Equal(NetworkProfileKind.Private, NetworkProfileClassifier.ClassifyCategories([NetworkProfileClassifier.NlmCategoryPrivate]));
        Assert.Equal(NetworkProfileKind.Domain, NetworkProfileClassifier.ClassifyCategories([NetworkProfileClassifier.NlmCategoryDomainAuthenticated]));
        Assert.Equal(
            NetworkProfileKind.Private,
            NetworkProfileClassifier.ClassifyCategories([NetworkProfileClassifier.NlmCategoryDomainAuthenticated, NetworkProfileClassifier.NlmCategoryPrivate]));
        Assert.Equal(NetworkProfileKind.Public, NetworkProfileClassifier.ClassifyCategories([NetworkProfileClassifier.NlmCategoryPublic]));
        Assert.Equal(
            NetworkProfileKind.Public,
            NetworkProfileClassifier.ClassifyCategories([NetworkProfileClassifier.NlmCategoryPrivate, NetworkProfileClassifier.NlmCategoryPublic]));
        Assert.Equal(
            NetworkProfileKind.Public,
            NetworkProfileClassifier.ClassifyCategories([NetworkProfileClassifier.NlmCategoryDomainAuthenticated, NetworkProfileClassifier.NlmCategoryPublic]));
    }

    private static string CreateTempDirectory()
    {
        var path = Path.Combine(Path.GetTempPath(), $"padlink-app-tests-{Guid.NewGuid():N}");
        Directory.CreateDirectory(path);
        return path;
    }
}
