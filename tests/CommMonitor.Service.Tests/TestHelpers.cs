using System.Runtime.CompilerServices;

namespace CommMonitor.Service.Tests;

/// <summary>
/// Provides helper methods for test cleanup operations.
/// </summary>
public static class TestHelpers
{
    /// <summary>
    /// Deletes a file if it exists, with retry logic for potential lock contention.
    /// </summary>
    /// <param name="path">The path to the file to delete.</param>
    /// <param name="maxRetries">Maximum number of retry attempts (default: 3).</param>
    /// <param name="delayMs">Delay between retries in milliseconds (default: 50).</param>
    public static void DeleteFileIfExists(
        string path,
        int maxRetries = 3,
        int delayMs = 50)
    {
        if (!File.Exists(path))
        {
            return;
        }

        for (int attempt = 0; attempt < maxRetries; attempt++)
        {
            try
            {
                File.Delete(path);
                return;
            }
            catch (IOException) when (attempt < maxRetries - 1)
            {
                Thread.Sleep(delayMs);
            }
        }

        // Final attempt without catching exception
        File.Delete(path);
    }

    /// <summary>
    /// Deletes a SQLite database file and its associated WAL and SHM files.
    /// </summary>
    /// <param name="dbPath">The path to the SQLite database file.</param>
    public static void DeleteSQLiteFiles(string dbPath)
    {
        DeleteFileIfExists(dbPath);
        DeleteFileIfExists(dbPath + "-shm");
        DeleteFileIfExists(dbPath + "-wal");
    }

    /// <summary>
    /// Deletes a directory recursively if it exists.
    /// </summary>
    /// <param name="path">The path to the directory to delete.</param>
    public static void DeleteDirectoryIfExists(string path)
    {
        if (Directory.Exists(path))
        {
            Directory.Delete(path, recursive: true);
        }
    }

    /// <summary>
    /// Performs cleanup for test session files including SQLite files and directory.
    /// </summary>
    /// <param name="dbPath">The path to the SQLite database file.</param>
    /// <param name="sessionRoot">The root directory for the session.</param>
    public static void CleanupSession(
        string dbPath,
        string? sessionRoot = null)
    {
        DeleteSQLiteFiles(dbPath);
        if (sessionRoot != null)
        {
            DeleteDirectoryIfExists(sessionRoot);
        }
    }
}