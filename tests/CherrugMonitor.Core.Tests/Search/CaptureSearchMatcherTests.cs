using System.Collections.Immutable;
using CherrugMonitor.Core.Models;
using CherrugMonitor.Core.Search;

namespace CherrugMonitor.Core.Tests.Search;

public sealed class CaptureSearchMatcherTests
{
    [Fact]
    public void IsMatch_finds_a_contiguous_HEX_pattern_with_wildcards()
    {
        CaptureEvent captureEvent = CreateEvent([0x01, 0x03, 0x00, 0xFF]);

        bool matched = CaptureSearchMatcher.IsMatch(captureEvent, "03 ?? FF", out string? error);

        Assert.True(matched);
        Assert.Null(error);
    }

    [Fact]
    public void IsMatch_returns_false_when_the_HEX_pattern_is_absent()
    {
        bool matched = CaptureSearchMatcher.IsMatch(
            new byte[] { 0x01, 0x03, 0x00, 0xFF },
            "03 FF",
            out string? error);

        Assert.False(matched);
        Assert.Null(error);
    }

    [Fact]
    public void IsMatch_returns_true_when_pattern_is_all_wildcards()
    {
        CaptureEvent captureEvent = CreateEvent([0x01, 0x02, 0x03]);

        bool matched = CaptureSearchMatcher.IsMatch(captureEvent, "?? ?", out string? error);

        Assert.True(matched);
        Assert.Null(error);
    }

    [Theory]
    [InlineData("")]
    [InlineData("0")]
    [InlineData("GG")]
    [InlineData("???")]
    [InlineData("01 100")]
    public void IsMatch_reports_invalid_HEX_patterns(string pattern)
    {
        bool matched = CaptureSearchMatcher.IsMatch(new byte[] { 0x01 }, pattern, out string? error);

        Assert.False(matched);
        Assert.False(string.IsNullOrWhiteSpace(error));
    }

    [Fact]
    public void IsMatch_with_capture_event_checks_search_text_against_payload()
    {
        CaptureEvent captureEvent = CreateEvent([0x01, 0x02, 0x03, 0x04]);

        bool matched = CaptureSearchMatcher.IsMatch(captureEvent, "02 03", CaptureKind.Write, out string? error);

        Assert.True(matched);
        Assert.Null(error);
    }

    [Fact]
    public void IsMatch_with_capture_event_handles_different_capture_kinds()
    {
        CaptureEvent writeEvent = CreateEvent([0x01, 0x02], CaptureKind.Write);
        CaptureEvent readEvent = CreateEvent([0x01, 0x02], CaptureKind.Read);

        bool writeMatched = CaptureSearchMatcher.IsMatch(writeEvent, "01", CaptureKind.Write, out _);
        bool readMatched = CaptureSearchMatcher.IsMatch(readEvent, "01", CaptureKind.Read, out _);

        Assert.True(writeMatched);
        Assert.True(readMatched);
    }

    [Fact]
    public void IsMatch_with_capture_event_handles_exact_match()
    {
        CaptureEvent captureEvent = CreateEvent([0xDE, 0xAD, 0xBE, 0xEF], CaptureKind.Read);

        bool matched = CaptureSearchMatcher.IsMatch(
            captureEvent,
            "DE AD BE EF",
            CaptureKind.Read,
            out string? error);

        Assert.True(matched);
        Assert.Null(error);
    }

    [Fact]
    public void IsMatch_with_capture_event_returns_false_for_kind_mismatch()
    {
        CaptureEvent writeEvent = CreateEvent([0x01, 0x02], CaptureKind.Write);

        bool matched = CaptureSearchMatcher.IsMatch(
            writeEvent,
            "01",
            CaptureKind.Read,
            out string? error);

        Assert.False(matched);
        Assert.False(string.IsNullOrWhiteSpace(error));
    }

    private static CaptureEvent CreateEvent(byte[] payload, CaptureKind kind = CaptureKind.Write) => new(
        1,
        0,
        1,
        42,
        kind,
        0,
        0,
        payload.Length,
        payload.Length,
        CaptureFlags.None,
        ImmutableArray.CreateRange(payload));
}
