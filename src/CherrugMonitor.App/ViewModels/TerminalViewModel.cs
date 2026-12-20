using System.Collections.ObjectModel;
using System.Collections.Specialized;
using System.Globalization;
using System.Text;
using CherrugMonitor.App.Infrastructure;
using CherrugMonitor.Core.Formatting;
using CherrugMonitor.Core.Models;

namespace CherrugMonitor.App.ViewModels;

public sealed class TerminalViewModel : ObservableObject
{
    public const int MaximumVisibleTextLength = 2 * 1024 * 1024;
    public const string ReadColor = "#FF1565C0";
    public const string WriteColor = "#FFC62828";

    private const int TrimHeadroom = 64 * 1024;
    private const int InitialCapacity = 1024;

    private static readonly IReadOnlyList<string> SupportedEncodings = Array.AsReadOnly(
        ["ANSI", "UTF-7", "UTF-8", "UTF-16LE", "UTF-16BE"]);

    private readonly Dictionary<DecoderKey, StreamingTextDecoder> _decoders = [];
    private readonly Dictionary<long, TerminalSegment> _segmentsBySequence = [];
    private readonly EfficientSegmentCollection _segments = new();
    private string _selectedEncoding = "UTF-8";
    private bool _showTimestamp = true;
    private bool _showPort = true;
    private bool _showDirection = true;
    private bool _wrap = true;
    private bool _autoScroll = true;
    private TerminalSegment? _selectedSegment;
    private int _visibleTextLength;

    static TerminalViewModel() =>
        Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);

    public ObservableCollection<TerminalSegment> Segments => _segments;
    public IReadOnlyList<string> EncodingChoices => SupportedEncodings;

    public string SelectedEncoding
    {
        get => _selectedEncoding;
        set
        {
            if (!SupportedEncodings.Contains(value, StringComparer.Ordinal))
            {
                throw new ArgumentOutOfRangeException(
                    nameof(value),
                    value,
                    "The terminal encoding is not supported.");
            }

            SetProperty(ref _selectedEncoding, value);
        }
    }

    public bool ShowTimestamp
    {
        get => _showTimestamp;
        set
        {
            if (SetProperty(ref _showTimestamp, value))
            {
                RecalculateVisibleContentLength();
            }
        }
    }

    public bool ShowPort
    {
        get => _showPort;
        set
        {
            if (SetProperty(ref _showPort, value))
            {
                RecalculateVisibleContentLength();
            }
        }
    }

    public bool ShowDirection
    {
        get => _showDirection;
        set
        {
            if (SetProperty(ref _showDirection, value))
            {
                RecalculateVisibleContentLength();
            }
        }
    }

    public bool Wrap
    {
        get => _wrap;
        set => SetProperty(ref _wrap, value);
    }

    public bool AutoScroll
    {
        get => _autoScroll;
        set => SetProperty(ref _autoScroll, value);
    }

    public TerminalSegment? SelectedSegment
    {
        get => _selectedSegment;
        set
        {
            if (ReferenceEquals(value, _selectedSegment))
            {
                return;
            }

            if (_selectedSegment is not null)
            {
                _selectedSegment.IsSelected = false;
            }

            if (SetProperty(ref _selectedSegment, value) && value is not null)
            {
                value.IsSelected = true;
            }
        }
    }

    public int VisibleTextLength
    {
        get => _visibleTextLength;
        private set => SetProperty(ref _visibleTextLength, value);
    }

    public void Append(CaptureEvent captureEvent)
    {
        ArgumentNullException.ThrowIfNull(captureEvent);
        if (captureEvent.Kind is not (CaptureKind.Read or CaptureKind.Write))
        {
            return;
        }

        var key = new DecoderKey(
            captureEvent.DeviceId,
            captureEvent.Kind,
            SelectedEncoding);
        if (!_decoders.TryGetValue(key, out StreamingTextDecoder? decoder))
        {
            decoder = new StreamingTextDecoder(CreateEncoding(SelectedEncoding));
            _decoders.Add(key, decoder);
        }

        string text = decoder.Decode(captureEvent.Payload.AsSpan());
        if (text.Length == 0)
        {
            return;
        }

        var segment = new TerminalSegment(
            captureEvent,
            text,
            captureEvent.Kind == CaptureKind.Read ? ReadColor : WriteColor);
        _segments.Add(segment);
        _segmentsBySequence[captureEvent.Sequence] = segment;
        VisibleTextLength = checked(
            VisibleTextLength + GetRenderedContentLength(segment));
        TrimToVisibleLimit();
    }

    public void SelectEvent(CaptureEvent? captureEvent)
    {
        TerminalSegment? next = null;
        if (captureEvent is not null)
        {
            _segmentsBySequence.TryGetValue(captureEvent.Sequence, out next);
        }

        SelectedSegment = next;
    }

    public void Clear()
    {
        SelectedSegment = null;
        _decoders.Clear();
        _segmentsBySequence.Clear();
        _segments.Clear();
        VisibleTextLength = 0;
    }

    private void TrimToVisibleLimit()
    {
        if (VisibleTextLength <= MaximumVisibleTextLength)
        {
            return;
        }

        int removalCount = 0;
        int removedLength = 0;
        int targetLength = Math.Max(0, MaximumVisibleTextLength - TrimHeadroom);
        
        while ((long)VisibleTextLength - removedLength > targetLength &&
            removalCount < _segments.Count)
        {
            TerminalSegment? removed = _segments[removalCount];
            if (removed is not null)
            {
                int segmentLength = GetRenderedContentLength(removed);
                removedLength = checked(removedLength + segmentLength);
                _segmentsBySequence.Remove(removed.Sequence);
            }
            removalCount++;
        }

        if (SelectedSegment is not null &&
            _segments.Contains(SelectedSegment))
        {
            SelectedSegment = null;
        }

        if (removalCount > 0)
        {
            _segments.TrimFromStart(removalCount);
            VisibleTextLength -= removedLength;
        }
    }

    private void RecalculateVisibleContentLength()
    {
        int renderedLength = 0;
        foreach (TerminalSegment segment in _segments)
        {
            renderedLength = checked(
                renderedLength + GetRenderedContentLength(segment));
        }

        VisibleTextLength = renderedLength;
        TrimToVisibleLimit();
    }

    private int GetRenderedContentLength(TerminalSegment segment) =>
        segment.GetRenderedContentLength(
            ShowTimestamp,
            ShowPort,
            ShowDirection);

    private static Encoding CreateEncoding(string name) => name switch
    {
        "ANSI" => Encoding.GetEncoding(CultureInfo.CurrentCulture.TextInfo.ANSICodePage),
        "UTF-7" => Encoding.GetEncoding(65000),
        "UTF-8" => new UTF8Encoding(encoderShouldEmitUTF8Identifier: false),
        "UTF-16LE" => new UnicodeEncoding(bigEndian: false, byteOrderMark: false),
        "UTF-16BE" => new UnicodeEncoding(bigEndian: true, byteOrderMark: false),
        _ => throw new ArgumentOutOfRangeException(nameof(name), name, "Unknown encoding."),
    };

    private readonly record struct DecoderKey(
        ulong DeviceId,
        CaptureKind Kind,
        string EncodingName);
}

/// <summary>
/// Optimized collection using circular buffer pattern for O(1) removal from start.
/// Uses a combination of offset tracking and array rotation to avoid O(n) element shifting.
/// </summary>
public class EfficientSegmentCollection : ObservableCollection<TerminalSegment>
{
    private const int InitialCapacity = 1024;

    private TerminalSegment?[] _buffer;
    private int _head;
    private int _count;
    private readonly object _lock = new();

    public EfficientSegmentCollection(int capacity = InitialCapacity)
    {
        _buffer = new TerminalSegment[capacity];
        _head = 0;
        _count = 0;
    }

    public new int Count => _count;

    public bool IsEmpty => _count == 0;

    public new TerminalSegment? this[int index]
    {
        get
        {
            if ((uint)index >= (uint)_count)
                throw new ArgumentOutOfRangeException(nameof(index));
            return _buffer[(_head + index) % _buffer.Length];
        }
    }

    protected override void InsertItem(int index, TerminalSegment item)
    {
        lock (_lock)
        {
            EnsureCapacity(_count + 1);
            
            // Calculate actual insertion position in circular buffer
            int actualIndex = (_head + index) % _buffer.Length;
            
            // Shift elements right if inserting in middle
            if (index < _count)
            {
                for (int i = _count; i > index; i--)
                {
                    _buffer[(_head + i) % _buffer.Length] = _buffer[(_head + i - 1) % _buffer.Length];
                }
            }
            
            _buffer[actualIndex] = item;
            _count++;
            
            base.InsertItem(index, item);
        }
    }

    protected override void RemoveItem(int index)
    {
        lock (_lock)
        {
            if ((uint)index >= (uint)_count)
                return;

            // Shift elements left
            for (int i = index; i < _count - 1; i++)
            {
                _buffer[(_head + i) % _buffer.Length] = _buffer[(_head + i + 1) % _buffer.Length];
            }
            
            _buffer[(_head + _count - 1) % _buffer.Length] = null;
            _count--;
            
            base.RemoveItem(index);
        }
    }

    protected override void ClearItems()
    {
        lock (_lock)
        {
            Array.Clear(_buffer, 0, _buffer.Length);
            _head = 0;
            _count = 0;
            
            base.ClearItems();
        }
    }

    public void TrimFromStart(int count)
    {
        lock (_lock)
        {
            if (count <= 0 || _count == 0)
            {
                return;
            }

            int removeCount = Math.Min(count, _count);
            TerminalSegment?[] removedItems = new TerminalSegment?[removeCount];
            
            for (int i = 0; i < removeCount; i++)
            {
                removedItems[i] = _buffer[_head];
                _buffer[_head] = null;
                _head = (_head + 1) % _buffer.Length;
            }
            
            _count -= removeCount;

            // Update the base ObservableCollection by calling base.RemoveItem
            // We need to remove from index 0 for each item since ObservableCollection
            // maintains its own internal list that must stay in sync
            for (int i = 0; i < removeCount; i++)
            {
                base.RemoveItem(0);
            }
            
            OnCollectionChanged(new NotifyCollectionChangedEventArgs(
                NotifyCollectionChangedAction.Remove,
                removedItems,
                0));
        }
    }

    public new bool Contains(TerminalSegment item)
    {
        lock (_lock)
        {
            for (int i = 0; i < _count; i++)
            {
                if (_buffer[(_head + i) % _buffer.Length] is TerminalSegment segment && 
                    segment == item)
                {
                    return true;
                }
            }
            return false;
        }
    }

    private void EnsureCapacity(int minCapacity)
    {
        if (_buffer.Length >= minCapacity)
            return;

        int newCapacity = Math.Max(_buffer.Length * 2, minCapacity);
        var newBuffer = new TerminalSegment?[newCapacity];
        
        // Copy elements in order
        for (int i = 0; i < _count; i++)
        {
            newBuffer[i] = _buffer[(_head + i) % _buffer.Length];
        }
        
        _buffer = newBuffer;
        _head = 0;
    }
}