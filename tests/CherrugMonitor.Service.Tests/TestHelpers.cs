using Microsoft.Data.Sqlite;
using System;
using System.IO;
using System.Threading;

namespace CherrugMonitor.Service.Tests;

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

        SqliteConnection.ClearAllPools();
        for (int attempt = 0; attempt < maxRetries; attempt++)
        {
            try
            {
                File.Delete(path);
                return;
            }
            catch (IOException) when (attempt < maxRetries - 1)
            {
                SqliteConnection.ClearAllPools();
                GC.Collect();
                GC.WaitForPendingFinalizers();
                Thread.Sleep(delayMs);
            }
        }

        // Final attempt without catching exception
        SqliteConnection.ClearAllPools();
        GC.Collect();
        GC.WaitForPendingFinalizers();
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
    /// Clears all SQLite connection pools to release file locks before cleanup.
    /// This must be called before attempting to delete SQLite files.
    /// </summary>
    public static void ClearSQLitePools()
    {
        SqliteConnection.ClearAllPools();
    }

    /// <summary>
    /// Deletes a directory recursively if it exists.
    /// Includes cleanup of SQLite connection pools before deletion.
    /// </summary>
    /// <param name="path">The path to the directory to delete.</param>
    public static void DeleteDirectoryIfExists(string path)
    {
        ClearSQLitePools();
        if (Directory.Exists(path))
        {
            Directory.Delete(path, recursive: true);
        }
    }

    /// <summary>
    /// Safely deletes a directory recursively with retry logic for potential lock contention.
    /// Calls ClearAllPools before the first attempt and on each retry to release SQLite file locks.
    /// </summary>
    /// <param name="directory">The path to the directory to delete.</param>
    /// <param name="maxRetries">Maximum number of retry attempts (default: 5).</param>
    /// <param name="delayMs">Delay between retries in milliseconds (default: 50).</param>
    public static void SafeDeleteDirectory(string directory, int maxRetries = 5, int delayMs = 50)
    {
        if (!Directory.Exists(directory))
        {
            return;
        }

        ClearSQLitePools();
        for (int i = 0; i < maxRetries; i++)
        {
            try
            {
                Directory.Delete(directory, recursive: true);
                return;
            }
            catch (IOException) when (i < maxRetries - 1)
            {
                ClearSQLitePools();
                Thread.Sleep(delayMs);
            }
        }

        // Final attempt
        Directory.Delete(directory, recursive: true);
    }

    /// <summary>
    /// Safely deletes a directory recursively with retry logic and forced garbage collection.
    /// Calls ClearAllPools and GC.Collect in each retry attempt to release SQLite file locks.
    /// </summary>
    /// <param name="directory">The path to the directory to delete.</param>
    /// <param name="maxRetries">Maximum number of retry attempts (default: 5).</param>
    /// <param name="delayMs">Delay between retries in milliseconds (default: 50).</param>
    public static void SafeDeleteDirectoryWithGC(string directory, int maxRetries = 5, int delayMs = 50)
    {
        if (!Directory.Exists(directory))
        {
            return;
        }

        ClearSQLitePools();
        for (int i = 0; i < maxRetries; i++)
        {
            try
            {
                Directory.Delete(directory, recursive: true);
                return;
            }
            catch (IOException) when (i < maxRetries - 1)
            {
                ClearSQLitePools();
                GC.Collect();
                GC.WaitForPendingFinalizers();
                Thread.Sleep(delayMs);
            }
        }

        // Final attempt
        ClearSQLitePools();
        GC.Collect();
        GC.WaitForPendingFinalizers();
        Directory.Delete(directory, recursive: true);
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
        ClearSQLitePools();
        DeleteSQLiteFiles(dbPath);
        if (sessionRoot != null)
        {
            SafeDeleteDirectory(sessionRoot);
        }
    }
}