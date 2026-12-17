#include "Driver.h"

static VOID
CherrugResetRequestContext(
    _Inout_ PREQUEST_CONTEXT Context)
{
    WDFMEMORY eventMemory;

    eventMemory = Context->EventMemory;
    Context->EventMemory = NULL;
    if (eventMemory != NULL)
    {
        WdfObjectDelete(eventMemory);
    }

    RtlZeroMemory(Context, sizeof(*Context));
}

static PREQUEST_CONTEXT
CherrugAcquireRequestContext(
    _In_ WDFREQUEST Request)
{
    WDF_OBJECT_ATTRIBUTES attributes;
    PREQUEST_CONTEXT requestContext;
    NTSTATUS status;

    requestContext = NULL;
    WDF_OBJECT_ATTRIBUTES_INIT_CONTEXT_TYPE(
        &attributes,
        REQUEST_CONTEXT);
    status = WdfObjectAllocateContext(
        Request,
        &attributes,
        (PVOID*)&requestContext);
    if ((status != STATUS_OBJECT_NAME_EXISTS) &&
        !NT_SUCCESS(status))
    {
        return NULL;
    }
    if (requestContext == NULL)
    {
        return NULL;
    }

    CherrugResetRequestContext(requestContext);
    return requestContext;
}

static BOOLEAN
CherrugDeviceCaptureIsEnabled(
    _In_ PDEVICE_CONTEXT DeviceContext)
{
    PDRIVER_CONTEXT driverContext;
    BOOLEAN selected;

    driverContext = CherrugGetDriverContext(DeviceContext->Driver);
    WdfSpinLockAcquire(driverContext->SpinLock);
    selected = CherrugCaptureDeviceIsSelected(
        driverContext->CaptureState,
        DeviceContext->DeviceIdHash,
        driverContext->SelectedDeviceHashes,
        driverContext->SelectedDeviceCount);
    WdfSpinLockRelease(driverContext->SpinLock);

    return selected;
}

static BOOLEAN
CherrugTrySendCapturedRequest(
    _In_ WDFQUEUE Queue,
    _In_ WDFREQUEST Request,
    _In_ ULONG Kind,
    _In_ ULONG IoctlCode,
    _In_ SIZE_T RequestedLength,
    _In_ CMON_CAPTURE_DIRECTION Direction)
{
    WDFDEVICE device;
    PDEVICE_CONTEXT deviceContext;
    PREQUEST_CONTEXT requestContext;
    WDF_OBJECT_ATTRIBUTES memoryAttributes;
    PCMON_EVENT_SLOT event;
    PVOID inputBuffer;
    SIZE_T inputBufferLength;
    ULONG availableLength;
    CMON_CAPTURE_PAYLOAD_PLAN payloadPlan;
    NTSTATUS status;

    if (!CherrugCaptureLengthIsRepresentable(RequestedLength))
    {
        return FALSE;
    }

    device = WdfIoQueueGetDevice(Queue);
    deviceContext = CherrugGetDeviceContext(device);
    if (!CherrugDeviceCaptureIsEnabled(deviceContext))
    {
        return FALSE;
    }

    requestContext = CherrugAcquireRequestContext(Request);
    if (requestContext == NULL)
    {
        return FALSE;
    }

    WDF_OBJECT_ATTRIBUTES_INIT(&memoryAttributes);
    memoryAttributes.ParentObject = Request;
    status = WdfMemoryCreate(
        &memoryAttributes,
        NonPagedPoolNx,
        CMON_POOL_TAG,
        sizeof(CMON_EVENT_SLOT),
        &requestContext->EventMemory,
        (PVOID*)&event);
    if (!NT_SUCCESS(status))
    {
        CherrugResetRequestContext(requestContext);
        return FALSE;
    }

    requestContext->Device = device;
    requestContext->Direction = Direction;
    requestContext->Metadata.QpcTicks =
        KeQueryPerformanceCounter(NULL).QuadPart;
    requestContext->Metadata.DeviceId = deviceContext->DeviceIdHash;
    requestContext->Metadata.ProcessId =
        IoGetRequestorProcessId(WdfRequestWdmGetIrp(Request));
    requestContext->Metadata.Kind = Kind;
    requestContext->Metadata.IoctlCode = IoctlCode;
    requestContext->Metadata.RequestedLength = (ULONG)RequestedLength;

    if (Direction == CherrugCaptureDirectionInput)
    {
        inputBuffer = NULL;
        inputBufferLength = 0;
        if (RequestedLength != 0)
        {
            status = WdfRequestRetrieveInputBuffer(
                Request,
                1,
                &inputBuffer,
                &inputBufferLength);
            if (!NT_SUCCESS(status))
            {
                CherrugResetRequestContext(requestContext);
                return FALSE;
            }
        }

        availableLength = CherrugCaptureLengthIsRepresentable(inputBufferLength)
            ? (ULONG)inputBufferLength
            : MAXULONG;
        payloadPlan = CherrugCapturePlanPayload(
            Direction,
            (ULONG)RequestedLength,
            0,
            availableLength,
            TRUE);
        requestContext->SnapshotLength = payloadPlan.PayloadLength;
        requestContext->SnapshotFlags = payloadPlan.Flags;
        if (!CherrugCaptureCopyPayload(
                event->Payload,
                CMON_MAX_PAYLOAD,
                (const uint8_t*)inputBuffer,
                payloadPlan.PayloadLength))
        {
            CherrugResetRequestContext(requestContext);
            return FALSE;
        }
    }

    WdfRequestFormatRequestUsingCurrentType(Request);
    WdfRequestSetCompletionRoutine(
        Request,
        CherrugEvtCaptureRequestCompletion,
        requestContext);
    if (WdfRequestSend(
            Request,
            WdfDeviceGetIoTarget(device),
            WDF_NO_SEND_OPTIONS))
    {
        return TRUE;
    }

    status = WdfRequestGetStatus(Request);
    CherrugResetRequestContext(requestContext);
    WdfRequestComplete(Request, status);
    return TRUE;
}

VOID
CherrugEvtIoRead(
    _In_ WDFQUEUE Queue,
    _In_ WDFREQUEST Request,
    _In_ SIZE_T Length)
{
    if (!CherrugTrySendCapturedRequest(
            Queue,
            Request,
            CMON_EVENT_READ,
            0,
            Length,
            CherrugCaptureDirectionOutput))
    {
        CherrugMonitorEvtIoDefault(Queue, Request);
    }
}

VOID
CherrugEvtIoWrite(
    _In_ WDFQUEUE Queue,
    _In_ WDFREQUEST Request,
    _In_ SIZE_T Length)
{
    if (!CherrugTrySendCapturedRequest(
            Queue,
            Request,
            CMON_EVENT_WRITE,
            0,
            Length,
            CherrugCaptureDirectionInput))
    {
        CherrugMonitorEvtIoDefault(Queue, Request);
    }
}

VOID
CherrugEvtIoSerialDeviceControl(
    _In_ WDFQUEUE Queue,
    _In_ WDFREQUEST Request,
    _In_ SIZE_T OutputBufferLength,
    _In_ SIZE_T InputBufferLength,
    _In_ ULONG IoControlCode)
{
    CMON_CAPTURE_DIRECTION direction;
    SIZE_T requestedLength;

    direction = CherrugSerialIoctlDirection(IoControlCode);
    if (direction == CherrugCaptureDirectionInput)
    {
        requestedLength = InputBufferLength;
    }
    else if (direction == CherrugCaptureDirectionOutput)
    {
        requestedLength = OutputBufferLength;
    }
    else
    {
        CherrugMonitorEvtIoDefault(Queue, Request);
        return;
    }

    if (!CherrugTrySendCapturedRequest(
            Queue,
            Request,
            CMON_EVENT_IOCTL,
            IoControlCode,
            requestedLength,
            direction))
    {
        CherrugMonitorEvtIoDefault(Queue, Request);
    }
}

VOID
CherrugEvtCaptureRequestCompletion(
    _In_ WDFREQUEST Request,
    _In_ WDFIOTARGET Target,
    _In_ PWDF_REQUEST_COMPLETION_PARAMS Params,
    _In_ WDFCONTEXT Context)
{
    PREQUEST_CONTEXT requestContext;
    WDFMEMORY eventMemory;
    WDFDEVICE device;
    CMON_CAPTURE_METADATA metadata;
    CMON_CAPTURE_DIRECTION direction;
    ULONG snapshotLength;
    ULONG snapshotFlags;
    NTSTATUS lowerStatus;
    ULONG_PTR lowerInformation;
    BOOLEAN emitEvent;

    UNREFERENCED_PARAMETER(Target);

    requestContext = (PREQUEST_CONTEXT)Context;
    eventMemory = requestContext->EventMemory;
    device = requestContext->Device;
    metadata = requestContext->Metadata;
    direction = requestContext->Direction;
    snapshotLength = requestContext->SnapshotLength;
    snapshotFlags = requestContext->SnapshotFlags;
    lowerStatus = Params->IoStatus.Status;
    lowerInformation = Params->IoStatus.Information;
    emitEvent = eventMemory != NULL &&
        CherrugCaptureLengthIsRepresentable(lowerInformation);

    if (emitEvent)
    {
        PCMON_EVENT_SLOT event;
        SIZE_T eventMemoryLength;
        CMON_CAPTURE_PAYLOAD_PLAN payloadPlan;

        payloadPlan.PayloadLength = 0;
        payloadPlan.Flags = CMON_FLAG_NONE;
        event = (PCMON_EVENT_SLOT)WdfMemoryGetBuffer(
            eventMemory,
            &eventMemoryLength);
        if ((event == NULL) ||
            (eventMemoryLength < sizeof(CMON_EVENT_SLOT)))
        {
            emitEvent = FALSE;
        }
        else if (direction == CherrugCaptureDirectionInput)
        {
            payloadPlan.PayloadLength = snapshotLength;
            payloadPlan.Flags = snapshotFlags;
        }
        else
        {
            PVOID outputBuffer;
            SIZE_T outputBufferLength;
            ULONG availableLength;
            NTSTATUS bufferStatus;

            outputBuffer = NULL;
            outputBufferLength = 0;
            if (NT_SUCCESS(lowerStatus) &&
                (lowerInformation != 0) &&
                (metadata.RequestedLength != 0))
            {
                bufferStatus = WdfRequestRetrieveOutputBuffer(
                    Request,
                    1,
                    &outputBuffer,
                    &outputBufferLength);
                if (!NT_SUCCESS(bufferStatus))
                {
                    emitEvent = FALSE;
                }
            }

            availableLength =
                CherrugCaptureLengthIsRepresentable(outputBufferLength)
                    ? (ULONG)outputBufferLength
                    : MAXULONG;
            payloadPlan = CherrugCapturePlanPayload(
                direction,
                metadata.RequestedLength,
                (ULONG)lowerInformation,
                availableLength,
                NT_SUCCESS(lowerStatus));
            if (emitEvent &&
                !CherrugCaptureCopyPayload(
                    event->Payload,
                    CMON_MAX_PAYLOAD,
                    (const uint8_t*)outputBuffer,
                    payloadPlan.PayloadLength))
            {
                emitEvent = FALSE;
            }
        }

        if (emitEvent)
        {
            PDEVICE_CONTEXT deviceContext;
            PDRIVER_CONTEXT driverContext;

            CherrugCaptureInitializeEvent(
                event,
                &metadata,
                lowerStatus,
                (ULONG)lowerInformation,
                payloadPlan.PayloadLength,
                payloadPlan.Flags);
            deviceContext = CherrugGetDeviceContext(device);
            driverContext = CherrugGetDriverContext(deviceContext->Driver);
            (VOID)CherrugRingPush(driverContext, event);
        }
    }

    CherrugResetRequestContext(requestContext);
    WdfRequestCompleteWithInformation(
        Request,
        lowerStatus,
        lowerInformation);
}
