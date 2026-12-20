using System.Globalization;
using CherrugMonitor.Core.Models;

namespace CherrugMonitor.Core.Search;

public static class CaptureSearchMatcher
{
    public static bool IsMatch(
        CaptureEvent captureEvent,
        string hexPattern,
        out string? validationError)
    {
        ArgumentNullException.ThrowIfNull(captureEvent);
        return IsMatch(captureEvent.Payload.AsSpan(), hexPattern, out validationError);
    }

    public static bool IsMatch(
        CaptureEvent captureEvent,
        string hexPattern,
        CaptureKind kind,
        out string? validationError)
    {
        ArgumentNullException.ThrowIfNull(captureEvent);
        if (captureEvent.Kind != kind)
        {
            validationError = $"Capture kind mismatch: expected {kind}, got {captureEvent.Kind}.";
            return false;
        }
        return IsMatch(captureEvent.Payload.AsSpan(), hexPattern, out validationError);
    }

    public static bool IsMatch(
        ReadOnlySpan<byte> payload,
        string hexPattern,
        out string? validationError)
    {
        if (!TryParse(hexPattern, out PatternResult pattern, out validationError))
        {
            return false;
        }

        if (pattern.ConcreteLength == 0)
        {
            // Pattern contains only wildcards (??) - check if payload has matching length
            // A pattern of all wildcards matches if payload has at least pattern.Length bytes
            if (payload.Length < pattern.Length)
            {
                return false;
            }
            return true;
        }

        if (pattern.ConcreteLength > payload.Length)
        {
            return false;
        }

        // Use simple linear search when wildcards are present, as Boyer-Moore Horspool
        // requires careful handling of skip tables with wildcards
        if (pattern.WildcardLength > 0)
        {
            return SearchLinearWithWildcards(payload, pattern);
        }

        return SearchBoyerMooreHorspool(payload, pattern);
    }

    private static bool SearchLinearWithWildcards(ReadOnlySpan<byte> payload, PatternResult pattern)
    {
        int patternLength = pattern.Length;
        int payloadLength = payload.Length;

        for (int i = 0; i <= payloadLength - patternLength; i++)
        {
            bool matched = true;
            for (int j = 0; j < patternLength; j++)
            {
                byte? expected = pattern[j];
                if (expected.HasValue && expected.Value != payload[i + j])
                {
                    matched = false;
                    break;
                }
            }

            if (matched)
            {
                return true;
            }
        }

        return false;
    }

    private static bool SearchBoyerMooreHorspool(ReadOnlySpan<byte> payload, PatternResult pattern)
    {
        int patternLength = pattern.Length;
        int payloadLength = payload.Length;

        if (payloadLength < patternLength)
            return false;

        if (patternLength == 0)
            return false;

        // Build skip table (shift table) for concrete bytes only
        // For wildcards, we use minimum shift of 1
        var skipTable = pattern.BuildSkipTable();

        int i = 0;
        while (i <= payloadLength - patternLength)
        {
            bool matched = true;

            // Match from right to left (Boyer-Moore optimization)
            for (int j = patternLength - 1; j >= 0; j--)
            {
                byte? expected = pattern[j];
                if (expected.HasValue && expected.Value != payload[i + j])
                {
                    // Mismatch - use skip table
                    // Note: For Horspool, we should use the byte at mismatch position in text
                    // For simplicity with wildcards, we use the pattern byte's shift
                    byte shift = skipTable[payload[i + j]];
                    i += Math.Max(1, (int)shift);
                    matched = false;
                    break;
                }
            }

            if (matched)
            {
                return true;
            }
        }

        return false;
    }

    private static bool TryParse(
        string? hexPattern,
        out PatternResult pattern,
        out string? validationError)
    {
        if (string.IsNullOrWhiteSpace(hexPattern))
        {
            pattern = default;
            validationError = "HEX pattern cannot be empty.";
            return false;
        }

        string[] tokens = hexPattern.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries);
        pattern = PatternResult.Create(tokens.Length);

        for (int index = 0; index < tokens.Length; index++)
        {
            string token = tokens[index];
            if (token == "??" || token == "?")
            {
                pattern.SetWildcard(index);
                continue;
            }

            if (token.Length != 2 ||
                !byte.TryParse(token, NumberStyles.AllowHexSpecifier, CultureInfo.InvariantCulture, out byte value))
            {
                pattern = default;
                validationError = $"Invalid HEX token '{token}'. Use 00-FF, ?? or ?.";
                return false;
            }

            pattern.SetConcrete(index, value);
        }

        validationError = null;
        return true;
    }

    /// <summary>
    /// Optimized pattern representation for Boyer-Moore-Horspool search.
    /// Stores concrete bytes and their positions for efficient matching.
    /// </summary>
    private struct PatternResult
    {
        private readonly byte?[] _bytes;
        private readonly bool[] _isWildcard;

        public int Length { get; }
        public int ConcreteLength { get; private set; }
        public int WildcardLength { get; private set; }

        private PatternResult(int length)
        {
            _bytes = new byte?[length];
            _isWildcard = new bool[length];
            Length = length;
            ConcreteLength = 0;
            WildcardLength = 0;
        }

        public static PatternResult Create(int length) => new(length);

        public byte? this[int index] => _bytes[index];

        public void SetConcrete(int index, byte value)
        {
            _bytes[index] = value;
            _isWildcard[index] = false;
            ConcreteLength++;
        }

        public void SetWildcard(int index)
        {
            _bytes[index] = null;
            _isWildcard[index] = true;
            WildcardLength++;
        }

        public byte[] BuildSkipTable()
        {
            // Validate pattern length doesn't exceed byte range for skip table
            if (Length > 255)
            {
                throw new InvalidOperationException("Pattern length exceeds maximum supported length of 255 bytes.");
            }

            // Build a 256-entry skip table for each byte value
            // Default shift is pattern length
            // Specific bytes have shift based on their rightmost occurrence
            byte[] skipTable = new byte[256];
            Array.Fill(skipTable, (byte)Length);

            int lastConcreteIndex = Length - 1;
            while (lastConcreteIndex >= 0 && _isWildcard[lastConcreteIndex])
            {
                lastConcreteIndex--;
            }

            for (int i = 0; i <= lastConcreteIndex; i++)
            {
                byte? b = _bytes[i];
                if (b.HasValue)
                {
                    skipTable[b.Value] = (byte)(Length - 1 - i);
                }
            }

            return skipTable;
        }
    }
}