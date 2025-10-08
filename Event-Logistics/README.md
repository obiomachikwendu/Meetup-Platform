# Community Event Platform Smart Contract

A decentralized event management system built on the Stacks blockchain that enables trustless event creation, registration, and payment processing through smart contracts.

## Overview

This smart contract provides a complete solution for organizing and managing community events on-chain. Event organizers can create events with custom parameters, manage registrations, and collect admission fees automatically. Participants can register for events and pay through automated smart contract execution.

## Features

- Decentralized event creation and management
- Automated payment processing for ticket sales
- Capacity management and registration tracking
- Event modification with preservation of existing registrations
- Registration enable/disable controls
- Comprehensive read-only functions for event analytics
- Built-in validation and access control

## Core Functionality

### Event Creation

Organizers can create events with the following parameters:
- Title (up to 100 characters)
- Description (up to 500 characters)
- Venue/location (up to 200 characters)
- Scheduled time (block height)
- Capacity (1-1000 attendees)
- Ticket price (in microSTX)

### Event Management

- Update event details while maintaining existing registrations
- Enable or disable new registrations
- Automatic enforcement of capacity limits
- Creator-only access controls

### Participant Registration

- Register for events with automatic payment processing
- Cancel registrations
- Check registration status
- View remaining capacity

### Analytics and Monitoring

- Retrieve comprehensive event information
- Check registration counts and remaining spots
- Verify creator status
- Access platform-wide statistics

## Public Functions

### create-event

Creates a new event with specified parameters.

**Parameters:**
- `title` (string-ascii 100): Event name
- `description` (string-ascii 500): Event description
- `venue` (string-ascii 200): Event location
- `scheduled-time` (uint): Block height for event
- `capacity` (uint): Maximum number of attendees
- `ticket-price` (uint): Admission fee in microSTX

**Returns:** Event ID (uint)

**Errors:**
- ERR-NAME-REQUIRED: Title is empty
- ERR-DESCRIPTION-REQUIRED: Description is empty
- ERR-LOCATION-REQUIRED: Venue is empty
- ERR-INVALID-TIMESTAMP: Scheduled time is not in the future
- ERR-INVALID-CAPACITY: Capacity outside allowed range (1-1000)
- ERR-INVALID-FEE: Invalid ticket price

### modify-event

Updates existing event details. Only callable by event creator.

**Parameters:**
- `id` (uint): Event identifier
- `updated-title` (string-ascii 100): New title
- `updated-description` (string-ascii 500): New description
- `updated-venue` (string-ascii 200): New venue
- `updated-time` (uint): New scheduled time
- `updated-capacity` (uint): New capacity
- `updated-price` (uint): New ticket price

**Returns:** Boolean success indicator

**Errors:**
- ERR-EVENT-DOES-NOT-EXIST: Invalid event ID
- ERR-UNAUTHORIZED-ACCESS: Caller is not event creator
- ERR-CAPACITY-EXCEEDED: New capacity is less than current registrations
- All validation errors from create-event

### register-attendee

Registers the caller for an event and processes payment.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Boolean success indicator

**Errors:**
- ERR-EVENT-DOES-NOT-EXIST: Invalid event ID
- ERR-REGISTRATION-DISABLED: Event is not accepting registrations
- ERR-CAPACITY-EXCEEDED: Event is at full capacity
- ERR-ALREADY-REGISTERED: Caller is already registered
- ERR-PAYMENT-FAILED: STX transfer failed

### cancel-registration

Removes the caller's registration from an event.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Boolean success indicator

**Errors:**
- ERR-EVENT-DOES-NOT-EXIST: Invalid event ID
- ERR-NOT-REGISTERED: Caller is not registered for this event

### disable-registration

Closes registration for new attendees. Only callable by event creator.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Boolean success indicator

**Errors:**
- ERR-EVENT-DOES-NOT-EXIST: Invalid event ID
- ERR-UNAUTHORIZED-ACCESS: Caller is not event creator

### enable-registration

Opens registration for new attendees. Only callable by event creator.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Boolean success indicator

**Errors:**
- ERR-EVENT-DOES-NOT-EXIST: Invalid event ID
- ERR-UNAUTHORIZED-ACCESS: Caller is not event creator

## Read-Only Functions

### get-event-info

Retrieves complete event information.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Event data object containing all event details

### check-registration

Verifies if a principal is registered for an event.

**Parameters:**
- `id` (uint): Event identifier
- `attendee` (principal): Address to check

**Returns:** Boolean registration status

### get-registration-count

Returns total number of registered attendees.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Number of registered attendees (uint)

### verify-creator

Confirms if a principal is the event creator.

**Parameters:**
- `id` (uint): Event identifier
- `potential-creator` (principal): Address to verify

**Returns:** Boolean creator status

### get-registration-state

Returns current registration status for an event.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Boolean indicating if registration is open

### validate-event-id

Confirms whether an event ID exists.

**Parameters:**
- `id` (uint): Event identifier to validate

**Returns:** Boolean validity status

### get-remaining-capacity

Calculates available spots for an event.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Number of remaining spots (uint)

### get-platform-event-count

Returns total number of events created on the platform.

**Returns:** Total event count (uint)

### get-event-analytics

Provides comprehensive analytics for an event.

**Parameters:**
- `id` (uint): Event identifier

**Returns:** Object containing:
- `registered-participants`: Current registration count
- `total-capacity`: Maximum capacity
- `available-spots`: Remaining spots
- `is-full`: Boolean indicating if event is at capacity
- `accepting-registrations`: Current registration status

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-EVENT-DOES-NOT-EXIST | Event ID not found |
| u101 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| u102 | ERR-EVENT-ALREADY-EXISTS | Event ID already in use |
| u103 | ERR-CAPACITY-EXCEEDED | Event at maximum capacity |
| u104 | ERR-ALREADY-REGISTERED | User already registered |
| u105 | ERR-PAYMENT-FAILED | Payment transfer failed |
| u106 | ERR-REGISTRATION-DISABLED | Registration is closed |
| u107 | ERR-NAME-REQUIRED | Title cannot be empty |
| u108 | ERR-DESCRIPTION-REQUIRED | Description cannot be empty |
| u109 | ERR-LOCATION-REQUIRED | Venue cannot be empty |
| u110 | ERR-INVALID-TIMESTAMP | Invalid scheduled time |
| u111 | ERR-INVALID-CAPACITY | Capacity outside valid range |
| u112 | ERR-INVALID-FEE | Invalid ticket price |
| u113 | ERR-INVALID-EVENT-ID | Event ID does not exist |
| u114 | ERR-NOT-REGISTERED | User not registered for event |

## Constraints

- Minimum event capacity: 1 attendee
- Maximum event capacity: 1000 attendees
- Title length: 100 characters maximum
- Description length: 500 characters maximum
- Venue length: 200 characters maximum

## Usage Examples

### Creating an Event

```clarity
(contract-call? .event-platform create-event
    "Tech Meetup 2025"
    "Monthly gathering for blockchain developers"
    "Innovation Hub, Lagos"
    u1000000
    u50
    u1000000
)
```

### Registering for an Event

```clarity
(contract-call? .event-platform register-attendee u0)
```

### Checking Event Analytics

```clarity
(contract-call? .event-platform get-event-analytics u0)
```

## Security Considerations

- All state-changing functions include comprehensive validation
- Access control ensures only creators can modify their events
- Payment processing is atomic with registration
- Capacity limits are strictly enforced
- No refund mechanism is implemented (consider adding for production use)