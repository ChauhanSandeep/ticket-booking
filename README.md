# Ticket Booking System

A backend API for booking event tickets with a hold-then-confirm reservation pattern. Built with Spring Boot and H2 in-memory database.

## Features

- Event management (CRUD)
- Temporary seat reservation (hold) on specific seats with 5-minute expiry
- Booking confirmation from held seats
- Automatic cleanup of expired holds (scheduled every 60 seconds)
- Seat availability tracking with per-seat status breakdown
- Soft deletes for booking cancellations (audit trail)
- Pessimistic locking for concurrent booking safety

## Tech Stack

- Java 17
- Spring Boot 3.4
- Spring Data JPA (Hibernate)
- H2 In-Memory Database
- Gradle

## Getting Started

### Prerequisites

- Java 17+
- Docker (optional)

### Run Locally

```bash
./gradlew bootRun
```

The application starts on `http://localhost:8080`.
When using the default profile, two sample events are pre-loaded via `data.sql`.

### Run with Docker

```bash
docker-compose up --build
```

The compose setup starts PostgreSQL and runs the application with the `prod`
profile. The default profile continues to use the in-memory H2 database when
running with `./gradlew bootRun`.

### Production configuration

Production runs with `SPRING_PROFILES_ACTIVE=prod`, PostgreSQL, and Flyway
migrations. Set these environment variables before starting the container:

```bash
SPRING_DATASOURCE_URL=jdbc:postgresql://db-host:5432/ticketbooking
SPRING_DATASOURCE_USERNAME=ticketbooking
SPRING_DATASOURCE_PASSWORD=change-me
```

Kubernetes deployment examples and the Harness pipeline template are in
[`deploy/k8s/`](deploy/k8s/) and [`.harness/pipeline.yaml`](.harness/pipeline.yaml).
Copy the example Secret, replace the registry, database, cluster, and Harness
connector placeholders, and do not commit real credentials.

### Run Tests

```bash
./gradlew clean test
```

### H2 Console

Available at `http://localhost:8080/h2-console` when running locally.

- JDBC URL: `jdbc:h2:mem:ticketdb`
- Username: `sa`
- Password: (empty)

## Swagger UI

Interactive API documentation is available at `http://localhost:8080/swagger-ui.html` when the application is running.

OpenAPI spec: `http://localhost:8080/v3/api-docs`

## Documentation

Additional documentation lives in the [docs/](docs/) folder:

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — system design, hold-then-confirm pattern, concurrency strategy, and database schema.
- [docs/RUNBOOK.md](docs/RUNBOOK.md) — operational guide for running, testing, and troubleshooting.
- [docs/openapi.json](docs/openapi.json) — exported OpenAPI 3 specification.
- [docs/ticket-booking.postman_collection.json](docs/ticket-booking.postman_collection.json) — Postman collection for exercising the API.

## API Reference

### Events

#### Create Event
```bash
curl -X POST http://localhost:8080/api/v1/events \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Spring Concert",
    "description": "Annual spring concert",
    "location": "San Francisco, CA",
    "eventDate": "2026-08-15T19:00:00",
    "totalSeats": 100
  }'
```

#### List Events
```bash
curl http://localhost:8080/api/v1/events
```

#### Get Event
```bash
curl http://localhost:8080/api/v1/events/1
```

#### Update Event
```bash
curl -X PUT http://localhost:8080/api/v1/events/1 \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Spring Concert 2026",
    "location": "San Francisco, CA",
    "eventDate": "2026-08-15T19:00:00"
  }'
```

#### Delete Event
```bash
curl -X DELETE http://localhost:8080/api/v1/events/1
```

#### Get Availability (with per-seat breakdown)
```bash
curl http://localhost:8080/api/v1/events/1/availability
```

### Holds

#### Hold Specific Seats (5-minute reservation)
```bash
curl -X POST http://localhost:8080/api/v1/events/1/holds \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "user-123",
    "seatNumbers": ["1", "2", "3"]
  }'
```

#### Get Hold Status
```bash
curl http://localhost:8080/api/v1/holds/{holdId}
```

### Bookings

#### Confirm Booking (from hold)
```bash
curl -X POST http://localhost:8080/api/v1/bookings \
  -H "Content-Type: application/json" \
  -d '{
    "holdId": "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
  }'
```

#### Get Booking
```bash
curl http://localhost:8080/api/v1/bookings/{bookingReference}
```

#### Get User's Bookings
```bash
curl http://localhost:8080/api/v1/users/user-123/bookings
```

#### Cancel Booking (soft delete)
```bash
curl -X PATCH http://localhost:8080/api/v1/bookings/{bookingReference}/cancel
```

## Architecture

### Concurrency Strategy

The system uses **row-level locking at the narrowest granularity needed** per operation to prevent overbooking without retry loops:

- Hold creation claims seats atomically via a conditional `UPDATE ... WHERE status = AVAILABLE` (compare-and-set) and relies on a UNIQUE `(event_id, active_hold_key)` constraint to block duplicate holds per user — no event lock is taken
- Booking confirmation and expired-hold cleanup each take a pessimistic lock on the specific **hold row** they are working on, serialising only those two operations for the same hold
- Booking cancellation takes a pessimistic lock on the **booking row**
- Different events — and different holds within the same event — proceed concurrently
- Optimistic locking (`@Version`) is used separately for event CRUD updates

### Hold-Then-Confirm Pattern

1. User requests a hold on specific seats -> seats marked as HELD for 5 minutes
2. User confirms the hold -> seats transition from HELD to BOOKED
3. If not confirmed within 5 minutes, a scheduled cleanup releases the seats

### Database Schema

- `events` - Event details with optimistic locking version
- `seats` - Individual seat rows (one per physical seat) with AVAILABLE/HELD/BOOKED status
- `seat_holds` - Hold records with UUID public identifiers and expiry timestamps
- `bookings` - Booking records with soft delete support (CONFIRMED/CANCELED status)
