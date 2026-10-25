# Backend Core Platform — Architecture & Design Documentation

> **Status:** MVP / Modular Monolith  
> **Architecture goal:** Clean Architecture + light DDD + SOLID + Microservice-ready boundaries  
> **Primary stack:** NestJS, TypeScript, PostgreSQL, TypeORM, Redis, JWT, Argon2id

---

## 1. Project Overview

This project is a backend core platform designed to provide reusable foundations for authentication, authorization, user management, sessions/devices, auditing, and security.

The initial deployment model is a **Modular Monolith**. The architecture is intentionally designed so that individual modules can later be extracted into independent microservices without rewriting the domain and application layers.

### Main goals

- Strong module boundaries
- Clean dependency direction
- Business logic independent from infrastructure
- Explicit repository/application ports
- Transactional consistency for critical operations
- Secure authentication and refresh-token rotation
- RBAC authorization
- Auditable security-sensitive operations
- Testability
- Incremental path toward microservices

### Non-goals for the MVP

The project should not introduce distributed-system complexity before it is necessary.

The following are intentionally postponed:

- Kafka/RabbitMQ
- Distributed transactions
- Service mesh
- Kubernetes-specific architecture
- CQRS everywhere
- Event sourcing
- Multiple databases per module
- Full microservice deployment

---

# 2. Architecture Principles

The system follows this dependency direction:

```text
Presentation
     ↓
Application
     ↓
Domain

Infrastructure ─────→ Domain
```

Infrastructure must not become the owner of business rules.

### Rules

1. Domain does not depend on NestJS.
2. Domain does not depend on TypeORM.
3. Domain does not depend on PostgreSQL.
4. Application orchestrates business workflows.
5. Controllers only handle HTTP concerns.
6. Repositories are defined as ports.
7. Repository implementations live in Infrastructure.
8. TypeORM entities are not exposed to Application/Domain.
9. Modules communicate through explicit contracts.
10. Database transactions are controlled at the application boundary.
11. Cross-module database access should be avoided.
12. Generic abstractions are introduced only when they provide real value.

---

# 3. High-Level Architecture

```text
                    ┌──────────────────────┐
                    │       HTTP API       │
                    │ Controllers / Guards │
                    └──────────┬───────────┘
                               │
                               ▼
                    ┌──────────────────────┐
                    │     Application      │
                    │      Use Cases       │
                    └──────────┬───────────┘
                               │
                               ▼
                    ┌──────────────────────┐
                    │        Domain        │
                    │ Entities / Rules /   │
                    │ Repository Contracts │
                    └──────────┬───────────┘
                               ▲
                               │
                    ┌──────────┴───────────┐
                    │    Infrastructure    │
                    │ TypeORM / Redis /    │
                    │ JWT / External APIs  │
                    └──────────────────────┘
```

---

# 4. Modular Monolith Strategy

The application is split into business modules.

```text
src/
├── config/
├── database/
├── shared/
├── modules/
│   ├── user/
│   ├── auth/
│   ├── authorization/
│   └── audit-log/
└── app.module.ts
```

Each business module should follow:

```text
module/
├── domain/
│   ├── entities/
│   ├── repositories/
│   ├── value-objects/
│   └── constants/
├── application/
│   ├── use-cases/
│   ├── services/
│   └── dto/
├── infrastructure/
│   ├── persistence/
│   │   ├── entities/
│   │   ├── mappers/
│   │   └── repositories/
│   └── services/
├── presentation/
│   └── http/
└── module.ts
```

A module owns its internal implementation.

Other modules should not directly use:

- its TypeORM entities
- its TypeORM repositories
- its database tables
- its internal services

Instead, communication should happen through application services, use cases, or explicit ports.

---

# 5. Module Boundaries

## 5.1 User Module

Responsible for:

- User identity
- User profile
- User lifecycle
- User status
- Email verification state
- Basic user management

Current APIs:

```text
GET    /users/me
GET    /users
GET    /users/:id
PATCH  /users/:id
DELETE /users/:id
```

The User module must not own authentication sessions or authorization rules.

---

## 5.2 Auth Module

Responsible for:

- Login
- Logout
- Access tokens
- Refresh tokens
- Token rotation
- Sessions
- Devices
- Password hashing
- Authentication lifecycle

Relationship:

```text
User
  │
  ▼
Device
  │
  ▼
Session
  │
  ▼
SessionToken
```

---

## 5.3 Authorization Module

Responsible for:

- Roles
- Permissions
- Role assignment
- Role-permission assignment
- Permission checking

Permission format:

```text
resource.action
```

Examples:

```text
users.read
users.create
users.update
users.delete
users.manage_roles

sessions.read
sessions.revoke

roles.read
roles.create
roles.update
roles.delete

audit_logs.read
```

---

## 5.4 Audit Log Module

Responsible for:

- Business/security audit records
- Actor identification
- Action identification
- Resource identification
- Metadata
- IP address
- User agent
- Audit history queries

Audit logs are different from technical request logs.

---

# 6. User Domain

## User Status

```typescript
export enum UserStatus {
  ACTIVE = 'active',
  INACTIVE = 'inactive',
  SUSPENDED = 'suspended',
  PENDING = 'pending',
}
```

Important user operations:

```text
activate
deactivate
suspend
verifyEmail
changeEmail
changeUsername
changePassword
updateLastLogin
```

The User entity is responsible for maintaining valid domain state.

Controllers must not directly modify domain state.

---

# 7. User Profile

User profile is separated from the core identity record.

Conceptually:

```text
users
  │
  └── user_profiles
```

This avoids putting every optional profile attribute into the `users` table.

Typical profile information:

- first name
- last name
- date of birth
- phone
- avatar
- bio
- timezone
- locale

Identity and authentication data should remain separate from profile data.

---

# 8. Authentication Design

## Access Token

Access tokens are JWTs.

Payload:

```json
{
  "sub": "user-id",
  "sid": "session-id",
  "iat": 0,
  "exp": 0
}
```

The token contains only the information required for authentication context.

Do not put:

- roles
- permissions
- password information
- sensitive profile data

inside the access token.

---

# 9. Refresh Token Design

Refresh tokens are **opaque random values**, not JWTs.

Generation:

```text
crypto.randomBytes(64)
        ↓
base64url
        ↓
client receives raw token
        ↓
server stores SHA-256 hash
```

Database stores:

```text
token_hash
expires_at
revoked_at
replaced_by_token_id
reuse_detected_at
```

The raw refresh token must never be persisted.

---

# 10. Refresh Token Rotation

Normal flow:

```text
Refresh Token A
      │
      ▼
validate A
      │
      ▼
revoke A
      │
      ▼
create Refresh Token B
      │
      ▼
return B
```

If an already-used token is presented:

```text
Token A
  │
  ├── already revoked
  │
  ▼
possible token reuse
  │
  ▼
revoke session
  │
  ▼
reject request
```

Token rotation must be atomic.

A known implementation concern is that security revocation must not be rolled back by the same transaction that throws the reuse-detection error. The final implementation should ensure the session revocation is committed independently when token reuse is detected.

---

# 11. Password Security

Passwords are hashed using **Argon2id**.

Application code depends on:

```typescript
export const PASSWORD_HASHER = Symbol('PASSWORD_HASHER');

export interface PasswordHasher {
  hash(password: string): Promise<string>;
  verify(password: string, passwordHash: string): Promise<boolean>;
}
```

The domain/application layers do not know that Argon2 is being used.

This allows the implementation to change without changing business logic.

---

# 12. ID Generation

ID generation is abstracted:

```typescript
export const ID_GENERATOR = Symbol('ID_GENERATOR');

export interface IdGenerator {
  generate(): string;
}
```

Current implementation uses UUID.

Future implementations can use UUIDv7 or another strategy without changing domain logic.

---

# 13. Authorization / RBAC

Authorization uses:

```text
User
  │
  ▼
UserRole
  │
  ▼
Role
  │
  ▼
RolePermission
  │
  ▼
Permission
```

Permission check:

```text
userId
  ↓
user_roles
  ↓
roles
  ↓
role_permissions
  ↓
permissions
  ↓
permission code
```

Example:

```text
users.manage_roles
```

---

# 14. Authorization Guards

Authentication:

```text
JwtAuthGuard
```

Authorization:

```text
PermissionGuard
```

Example:

```typescript
@UseGuards(JwtAuthGuard, PermissionGuard)
@RequirePermission(PermissionCode.ROLES_UPDATE)
```

Responsibilities:

### JwtAuthGuard

- Extract Bearer token
- Verify JWT
- Validate `sub`
- Validate `sid`
- Validate session
- Attach authenticated user context

### PermissionGuard

- Read required permission metadata
- Check authorization service
- Return 403 when permission is missing

Authentication failure:

```text
401 Unauthorized
```

Authorization failure:

```text
403 Forbidden
```

---

# 15. Permission Constants

Permissions should not be scattered as string literals.

Use:

```typescript
export const PermissionCode = {
  USERS_READ: 'users.read',
  USERS_CREATE: 'users.create',
  USERS_UPDATE: 'users.update',
  USERS_DELETE: 'users.delete',
  USERS_MANAGE_ROLES: 'users.manage_roles',

  SESSIONS_READ: 'sessions.read',
  SESSIONS_REVOKE: 'sessions.revoke',

  AUDIT_LOGS_READ: 'audit_logs.read',

  ROLES_READ: 'roles.read',
  ROLES_CREATE: 'roles.create',
  ROLES_UPDATE: 'roles.update',
  ROLES_DELETE: 'roles.delete',
} as const;
```

Usage:

```typescript
@RequirePermission(PermissionCode.ROLES_UPDATE)
```

---

# 16. System Roles

System roles cannot be modified or deleted.

Example:

```text
admin
user
```

System role protection belongs to the Role domain/application layer, not the controller.

Expected behavior:

```text
PATCH system role
        ↓
SystemRoleError

DELETE system role
        ↓
SystemRoleError
```

---

# 17. Role-Permission Management

Endpoints:

```text
GET /roles/:roleId/permissions
PUT /roles/:roleId/permissions
```

PUT semantics:

```json
{
  "permissionIds": [
    "permission-id-1",
    "permission-id-2"
  ]
}
```

The operation replaces the complete permission set.

Recommended behavior:

```text
PUT []
```

should be valid for non-system roles if the business rules allow a role with zero permissions.

The replacement must be transactional:

```text
BEGIN
  validate role
  validate permissions
  remove existing permissions
  assign new permissions
COMMIT
```

If any step fails:

```text
ROLLBACK
```

---

# 18. User Role Management

Endpoints:

```text
GET    /users/:userId/roles
POST   /users/:userId/roles
DELETE /users/:userId/roles/:roleId
```

Permission:

```text
users.manage_roles
```

A user may view their own roles without requiring the management permission if that behavior is intentionally supported.

Assignment/removal of roles requires:

```text
users.manage_roles
```

The User module should not directly depend on the Authorization module merely to validate a target user.

Database foreign keys should enforce referential integrity.

---

# 19. Audit Logging

Audit logs record security-sensitive and business-sensitive operations.

Example:

```text
role.created
role.updated
role.deleted

role.assigned
role.removed

role.permissions_updated

user.updated
user.deleted

session.revoked

auth.login_success
auth.login_failed
auth.logout
auth.refresh_token_reused
```

Audit record:

```text
actor_user_id
action
resource_type
resource_id
metadata
ip_address
user_agent
created_at
```

Example:

```json
{
  "actorUserId": "admin-id",
  "action": "role.permissions_updated",
  "resourceType": "role",
  "resourceId": "role-id",
  "metadata": {
    "permissionIds": [
      "permission-1",
      "permission-2"
    ]
  }
}
```

---

# 20. Audit vs Request Logs vs Security Events

These concepts must remain separate.

## Request Logs

Technical HTTP information:

```text
method
path
status
duration
request_id
ip
user_agent
```

## Audit Logs

Business/security action:

```text
Admin changed role permissions.
```

## Security Events

Security signals:

```text
Refresh token reuse detected.
Multiple failed logins detected.
Suspicious session activity.
```

## User Activities

Product-level activity:

```text
User updated profile.
User viewed dashboard.
```

## User Events

Analytics/event-stream data.

## Login Attempts

Authentication-specific attempts:

```text
success
failure
IP
identifier
timestamp
reason
```

These tables should not be merged simply to reduce the number of tables.

---

# 21. Unit of Work

Critical workflows use a Unit of Work.

```typescript
export interface UnitOfWork {
  execute<T>(
    work: (repositories: TransactionRepositories) => Promise<T>,
  ): Promise<T>;
}
```

Transaction repositories currently include:

```text
users
userProfiles
roles
permissions
userRoles
rolePermissions
devices
sessions
sessionTokens
auditLogs
```

Typical transaction:

```text
BEGIN
    update business state
    update relationship
    write audit log
COMMIT
```

The Unit of Work is infrastructure-backed but exposed through an application abstraction.

---

# 22. Repository Pattern

Repositories are defined as interfaces/ports.

Example:

```typescript
export const ROLE_REPOSITORY = Symbol('ROLE_REPOSITORY');

export interface RoleRepository {
  findById(id: string): Promise<Role | null>;
  findByCode(code: string): Promise<Role | null>;
  findMany(input: {
    offset: number;
    limit: number;
  }): Promise<{
    items: Role[];
    total: number;
  }>;
  save(role: Role): Promise<Role>;
  delete(id: string): Promise<void>;
}
```

Infrastructure implements the contract:

```text
RoleRepository
      ▲
      │
TypeOrmRoleRepository
```

Application depends on the interface, not TypeORM.

---

# 23. Domain ↔ Persistence Mapping

TypeORM entities are not domain entities.

```text
Domain Entity
     │
     ▼
Mapper
     │
     ▼
TypeORM Entity
```

Example:

```text
Role
  ↕
RoleMapper
  ↕
RoleOrmEntity
```

This prevents persistence concerns from leaking into the domain.

---

# 24. Database Design

Primary database:

```text
PostgreSQL
```

Conventions:

- UUID primary keys
- `snake_case` database columns
- `camelCase` TypeScript properties
- `TIMESTAMPTZ` for timestamps
- UTC
- Foreign keys
- Explicit indexes
- Migration-first
- `synchronize: false`

---

# 25. Core Tables

## Identity

```text
users
user_profiles
user_identities
```

## Authentication

```text
devices
sessions
session_tokens
```

## Authorization

```text
roles
permissions
role_permissions
user_roles
```

## Security / Audit

```text
audit_logs
security_events
login_attempts
api_keys
```

## Tracking

```text
user_activities
user_events
request_logs
```

Optional future:

```text
organizations
organization_members
```

---

# 26. Important Database Rules

Do not use PostgreSQL enums for values that are expected to evolve frequently.

Prefer:

```text
varchar
```

combined with domain/application validation.

For soft-deletable records, partial unique indexes can be used.

Example:

```sql
CREATE UNIQUE INDEX uq_users_email_active
ON users (email)
WHERE deleted_at IS NULL;
```

This allows a deleted account's email to become reusable while maintaining uniqueness for active users.

---

# 27. Session Model

```text
User
 │
 ├── Device A
 │     ├── Session 1
 │     │     └── Refresh Token
 │     └── Session 2
 │
 └── Device B
       └── Session 3
```

A session represents an authenticated login context.

A device represents the client/device context.

A refresh token represents a credential used to rotate a session.

These concepts should not be merged into one table.

---

# 28. Logout

Logout revokes:

```text
Session
+
Session Tokens
```

Example:

```text
POST /auth/logout
```

The access JWT may still be cryptographically valid, but the session is no longer active.

Therefore `JwtAuthGuard` must validate both:

```text
JWT
+
Session
```

This enables immediate logout/revocation.

---

# 29. Device Management

A device may contain:

```text
fingerprint
type
platform
platform_version
app_version
name
model
manufacturer
browser
ip_address
country
timezone
trusted
status
last_seen_at
```

Fingerprint is only a security signal.

It must not be treated as a guaranteed unique identity.

---

# 30. API Design

General conventions:

```text
GET
POST
PATCH
PUT
DELETE
```

### GET

Used for retrieval.

### POST

Used for creation or non-idempotent commands.

### PATCH

Used for partial updates.

### PUT

Used when replacing a complete resource/sub-resource.

### DELETE

Used for removal/revocation.

---

# 31. Pagination

Standard pagination:

```text
page
limit
```

Example:

```text
GET /users?page=1&limit=20
```

Maximum limit:

```text
100
```

Internal repository uses:

```text
offset
limit
```

Conversion:

```text
offset = (page - 1) * limit
```

---

# 32. DTO Rules

DTOs belong to the Presentation/Application boundary.

Use:

```text
class-validator
class-transformer
```

Example:

```typescript
export class ListUsersDto {
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page = 1;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  limit = 20;
}
```

DTOs must not become domain entities.

---

# 33. Error Handling

Application/domain errors should use application error types.

Base:

```typescript
export abstract class AppError extends Error {
  protected constructor(
    message: string,
    public readonly code: string,
  ) {
    super(message);
    this.name = new.target.name;
  }
}
```

Examples:

```text
UserNotFoundError
RoleNotFoundError
PermissionNotFoundError

InvalidCredentialsError
InvalidAccessTokenError
InvalidRefreshTokenError

ForbiddenError
SystemRoleError
TokenReuseDetectedError
```

Global exception filtering should map these to HTTP responses.

Expected mapping:

```text
400 Bad Request
401 Unauthorized
403 Forbidden
404 Not Found
409 Conflict
422 Unprocessable Entity
500 Internal Server Error
```

Domain errors must not directly depend on NestJS HTTP exceptions.

---

# 34. Security Model

Security priorities:

1. Password hashing
2. Refresh token protection
3. Session revocation
4. RBAC
5. Input validation
6. Audit logging
7. Rate limiting
8. Secure headers
9. CORS
10. Secret management

Never log:

```text
password
password_hash
raw refresh token
access token
API key secret
session token
```

Sensitive values must be redacted.

---

# 35. Configuration

Configuration is centralized.

```text
config/
├── configuration.ts
├── env.validation.ts
└── index.ts
```

Environment variables include:

```env
APP_NAME
APP_ENV
APP_PORT
APP_API_PREFIX
APP_API_VERSION

DATABASE_HOST
DATABASE_PORT
DATABASE_NAME
DATABASE_USERNAME
DATABASE_PASSWORD
DATABASE_SSL
DATABASE_POOL_MIN
DATABASE_POOL_MAX

REDIS_HOST
REDIS_PORT
REDIS_PASSWORD
REDIS_DB

JWT_ACCESS_SECRET
JWT_ACCESS_EXPIRES_IN

AUTH_REFRESH_TOKEN_TTL_DAYS
AUTH_SESSION_TTL_DAYS

CORS_ORIGIN
LOG_LEVEL
```

Never hardcode secrets.

---

# 36. Redis

Redis is infrastructure.

Possible uses:

```text
rate limiting
temporary verification codes
password reset tokens
distributed locks
cache
session-related short-lived data
```

Redis must not be required by Domain.

Application depends on an abstraction when Redis functionality becomes part of a business workflow.

---

# 37. Logging

The application uses structured logging.

Recommended fields:

```text
request_id
user_id
session_id
method
path
status_code
duration_ms
service
environment
```

Do not log sensitive authentication material.

---

# 38. Request ID

Each HTTP request should have a request identifier.

Flow:

```text
HTTP Request
    ↓
request_id
    ↓
logger
    ↓
application
    ↓
audit/security logs
```

This enables tracing a business action across technical logs.

---

# 39. API Documentation

Swagger/OpenAPI should document:

- endpoints
- request DTOs
- response DTOs
- authentication
- authorization requirements
- error responses

JWT authentication should be documented as:

```text
Authorization: Bearer <access-token>
```

---

# 40. Testing Strategy

Testing pyramid:

```text
             E2E
           /     \
        Integration
       /           \
    Unit Tests
```

## Unit Tests

Focus on:

- Domain entities
- Value objects
- Use cases
- Permission logic
- Token rotation rules
- Session rules

## Integration Tests

Focus on:

- PostgreSQL repositories
- transactions
- constraints
- RBAC queries
- refresh-token persistence

## E2E Tests

Focus on:

```text
register/login
refresh/logout
user management
role management
permission management
role assignment
authorization
```

---

# 41. Critical Test Cases

Authentication:

```text
valid login
invalid password
inactive user
suspended user
expired access token
invalid access token
valid refresh
expired refresh
revoked refresh
refresh token reuse
logout
```

Authorization:

```text
user without permission → 403
user with permission → success
missing JWT → 401
invalid JWT → 401
```

Roles:

```text
create role
duplicate role code
update role
delete role
system role protection
```

Role permissions:

```text
assign permissions
replace permissions
remove all permissions
invalid permission ID
system role protection
transaction rollback
```

Audit:

```text
business operation creates audit record
failed transaction does not leave audit record
actor ID is correct
resource ID is correct
metadata is correct
```

---

# 42. Migration Strategy

Database schema changes are migration-first.

Never use:

```typescript
synchronize: true
```

Development:

```bash
npm run migration:generate -- src/database/migrations/Name
```

Run:

```bash
npm run migration:run
```

Rollback:

```bash
npm run migration:revert
```

Production must run versioned migrations as part of deployment.

---

# 43. Seed Strategy

Seeds must be idempotent.

System permissions should be created by stable codes.

Example:

```text
users.read
users.create
users.update
users.delete
users.manage_roles
roles.read
roles.create
roles.update
roles.delete
sessions.read
sessions.revoke
audit_logs.read
```

Admin role should receive the required system permissions.

User role should receive minimal permissions.

Seeds must be safe to execute multiple times.

---

# 44. Microservice Extraction Strategy

The system is intentionally designed for future extraction.

Current:

```text
                 Modular Monolith
                       │
        ┌──────────────┼──────────────┐
        ▼              ▼              ▼
      User            Auth      Authorization
        │              │              │
        └──────────────┼──────────────┘
                       ▼
                    PostgreSQL
```

Future:

```text
             API Gateway / BFF
                     │
       ┌─────────────┼─────────────┐
       ▼             ▼             ▼
   User Service  Auth Service  Authorization
       │             │             │
       ▼             ▼             ▼
    User DB       Auth DB       AuthZ DB
```

The extraction should happen only when justified by:

- scale
- team ownership
- deployment independence
- operational isolation
- domain complexity

---

# 45. Cross-Module Communication

Avoid:

```text
UserService
   ↓
Authorization TypeORM Repository
```

Prefer:

```text
User Application
       ↓
Authorization Port / Use Case
       ↓
Authorization Module
```

For future microservices:

```text
Application Port
       ↓
HTTP / gRPC / Message Adapter
       ↓
Remote Service
```

The domain should not know whether another module is local or remote.

---

# 46. Future Event-Driven Architecture

When asynchronous integration becomes necessary:

```text
Domain Event
    ↓
Outbox
    ↓
Message Broker
    ↓
Consumer
```

Possible broker:

```text
Kafka
RabbitMQ
```

Do not introduce a broker before there is a real requirement.

The Outbox pattern should be used for reliable publication of business events.

Example:

```text
RolePermissionsUpdated
UserDeleted
SessionRevoked
```

---

# 47. Outbox Pattern

Future transaction:

```text
BEGIN

update business data

insert audit log

insert outbox event

COMMIT
```

Then:

```text
Outbox Worker
      ↓
Message Broker
      ↓
Consumer
```

This prevents the failure scenario:

```text
DB committed
but
message publishing failed
```

---

# 48. Dependency Injection

Use symbols for infrastructure/application ports.

Example:

```typescript
export const USER_REPOSITORY = Symbol('USER_REPOSITORY');
```

Provider:

```typescript
{
  provide: USER_REPOSITORY,
  useClass: TypeOrmUserRepository,
}
```

Application:

```typescript
constructor(
  @Inject(USER_REPOSITORY)
  private readonly userRepository: UserRepository,
) {}
```

This keeps application logic independent from implementation details.

---

# 49. What Not To Do

Avoid:

```text
BaseRepository<T>
BaseService<T>
BaseController<T>
```

unless there is a proven repeated abstraction.

Avoid:

```text
Controller → TypeORM Repository
```

Avoid:

```text
Domain Entity → TypeORM decorators
```

Avoid:

```text
Module A → Module B's database tables
```

Avoid:

```text
JWT containing all permissions
```

Avoid:

```text
raw refresh tokens stored in database
```

Avoid:

```text
synchronize: true
```

Avoid introducing microservices only because the project is expected to become large.

---

# 50. Recommended Project Structure

```text
src/
├── config/
│   ├── configuration.ts
│   ├── env.validation.ts
│   └── index.ts
│
├── database/
│   ├── migrations/
│   ├── seeds/
│   ├── factories/
│   ├── database.config.ts
│   └── data-source.ts
│
├── shared/
│   ├── application/
│   │   ├── errors/
│   │   ├── ports/
│   │   └── transaction/
│   ├── infrastructure/
│   │   ├── database/
│   │   └── http/
│   │       └── filters/
│   └── shared.module.ts
│
├── modules/
│   │
│   ├── user/
│   │   ├── domain/
│   │   ├── application/
│   │   ├── infrastructure/
│   │   ├── presentation/
│   │   └── user.module.ts
│   │
│   ├── auth/
│   │   ├── domain/
│   │   ├── application/
│   │   ├── infrastructure/
│   │   ├── presentation/
│   │   └── auth.module.ts
│   │
│   ├── authorization/
│   │   ├── domain/
│   │   ├── application/
│   │   ├── infrastructure/
│   │   ├── presentation/
│   │   └── authorization.module.ts
│   │
│   └── audit-log/
│       ├── domain/
│       ├── application/
│       ├── infrastructure/
│       ├── presentation/
│       └── audit-log.module.ts
│
└── app.module.ts
```

---

# 51. Current API Surface

## Authentication

```text
POST /auth/login
POST /auth/refresh
POST /auth/logout
```

## Users

```text
GET    /users/me
GET    /users
GET    /users/:id
PATCH  /users/:id
DELETE /users/:id
```

## User Roles

```text
GET    /users/:userId/roles
POST   /users/:userId/roles
DELETE /users/:userId/roles/:roleId
```

## Roles

```text
GET    /roles
GET    /roles/:id
POST   /roles
PATCH  /roles/:id
DELETE /roles/:id
```

## Permissions

```text
GET /permissions
GET /permissions/:id
```

## Role Permissions

```text
GET /roles/:roleId/permissions
PUT /roles/:roleId/permissions
```

## Audit

Planned:

```text
GET /audit-logs
```

## Sessions

Planned:

```text
GET    /sessions
DELETE /sessions/:id
DELETE /sessions
```

---

# 52. Current Permission Matrix

| Resource | Action | Permission |
|---|---|---|
| Users | Read | `users.read` |
| Users | Create | `users.create` |
| Users | Update | `users.update` |
| Users | Delete | `users.delete` |
| Users | Manage roles | `users.manage_roles` |
| Sessions | Read | `sessions.read` |
| Sessions | Revoke | `sessions.revoke` |
| Roles | Read | `roles.read` |
| Roles | Create | `roles.create` |
| Roles | Update | `roles.update` |
| Roles | Delete | `roles.delete` |
| Audit Logs | Read | `audit_logs.read` |

---

# 53. Recommended Implementation Order

The backend should be developed in the following order:

```text
1. Foundation
   ↓
2. User
   ↓
3. Auth
   ↓
4. Sessions / Devices
   ↓
5. Authorization
   ↓
6. Roles
   ↓
7. Permissions
   ↓
8. User Role Management
   ↓
9. Role Permission Management
   ↓
10. Audit Logs
   ↓
11. Session Management API
   ↓
12. Refresh Token Security Hardening
   ↓
13. Error Handling
   ↓
14. Tests
   ↓
15. Rate Limiting / Security Hardening
   ↓
16. CI/CD
```

---

# 54. Production Hardening Checklist

Before production:

- [ ] Global validation pipe
- [ ] Global exception filter
- [ ] Authentication guards
- [ ] RBAC guards
- [ ] Rate limiting
- [ ] CORS configuration
- [ ] Helmet/security headers
- [ ] Request ID
- [ ] Structured logging
- [ ] Password policy
- [ ] Refresh-token reuse detection
- [ ] Session revocation
- [ ] Audit logging
- [ ] Database indexes
- [ ] Database migrations
- [ ] Backup strategy
- [ ] Health checks
- [ ] Readiness checks
- [ ] Graceful shutdown
- [ ] Environment validation
- [ ] Secret management
- [ ] Unit tests
- [ ] Integration tests
- [ ] E2E tests
- [ ] CI pipeline

---

# 55. Engineering Philosophy

The project follows a simple rule:

> **Build a modular monolith with boundaries strong enough that extracting a microservice later is an engineering decision, not an architectural rescue operation.**

The goal is not to maximize abstraction.

The goal is:

```text
Clear boundaries
+
Explicit dependencies
+
Strong domain rules
+
Transactional consistency
+
Secure authentication
+
Testability
+
Incremental scalability
```

The architecture should remain simple until complexity is justified by actual requirements.

---

# 56. Next Development Milestones

Immediate:

```text
Audit Log
├── repository
├── persistence
├── service
├── transaction integration
└── GET /audit-logs
```

Then:

```text
Device / Session Management
├── list sessions
├── revoke session
├── revoke all sessions
├── current session
└── device management
```

Then:

```text
Authentication Hardening
├── refresh token reuse fix
├── login attempts
├── rate limiting
├── security events
└── password policy
```

Then:

```text
Testing
├── domain tests
├── use-case tests
├── repository integration tests
└── E2E tests
```

Finally:

```text
Production Infrastructure
├── Redis
├── Docker
├── CI/CD
├── observability
├── health checks
└── deployment
```
