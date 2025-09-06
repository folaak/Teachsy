# Teachsy Smart Contract

A decentralized tutoring platform built on the Stacks blockchain that facilitates secure payments between students and tutors for academic sessions.

## Overview

This smart contract enables students to hire tutors, track tutoring sessions, and handle payments automatically. The platform ensures transparency, security, and fair compensation for educational services.

## Features

- **Tutor Registration**: Students can enroll tutors with custom hourly rates
- **Session Tracking**: Tutors can record their teaching hours for payment
- **Secure Payments**: Automated compensation system using STX tokens
- **Account Management**: Students can fund their accounts and withdraw unused funds
- **Tutor Control**: Students can pause/resume tutors as needed
- **Emergency Controls**: Platform owner can disable/enable the system

## Contract Architecture

### Data Structures

#### Tutors Map
Stores tutor information including:
- Associated student
- Session fee (per hour)
- Total sessions taught
- Total income earned
- Last payment timestamp
- Teaching status (active/paused)

#### Tutoring Sessions Map
Records individual sessions with:
- Session start/finish times
- Teaching duration
- Fee amount
- Payment processing status

#### Student Accounts Map
Manages student account balances for payments

## Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for transactions and payments

### Basic Usage Flow

1. **Student enrolls a tutor**
2. **Student funds their account**
3. **Tutor records teaching sessions**
4. **Student compensates tutor for sessions**

## Function Reference

### Public Functions

#### For Students

##### `enroll-tutor`
```clarity
(enroll-tutor (tutor principal) (session-fee uint))
```
- **Purpose**: Register a new tutor with specified hourly rate
- **Parameters**: 
  - `tutor`: Principal address of the tutor
  - `session-fee`: Fee per hour in microSTX
- **Restrictions**: Only callable when system is enabled, fee must be > 0

##### `modify-session-fee`
```clarity
(modify-session-fee (tutor principal) (revised-fee uint))
```
- **Purpose**: Update tutor's hourly rate
- **Parameters**:
  - `tutor`: Tutor's principal address
  - `revised-fee`: New fee per hour in microSTX
- **Restrictions**: Only the associated student can modify

##### `fund-student-account`
```clarity
(fund-student-account (amount uint))
```
- **Purpose**: Add STX to student account for paying tutors
- **Parameters**: `amount`: Amount in microSTX to deposit
- **Note**: Transfers STX from student wallet to contract

##### `compensate-tutor`
```clarity
(compensate-tutor (tutor principal) (lesson-id uint))
```
- **Purpose**: Pay tutor for a specific teaching session
- **Parameters**:
  - `tutor`: Tutor's principal address
  - `lesson-id`: Unique identifier for the session
- **Restrictions**: Only associated student, sufficient balance required

##### `pause-tutor` / `resume-tutor`
```clarity
(pause-tutor (tutor principal))
(resume-tutor (tutor principal))
```
- **Purpose**: Temporarily disable/enable tutor's ability to record sessions
- **Restrictions**: Only associated student can pause/resume

##### `withdraw-student-funds`
```clarity
(withdraw-student-funds (amount uint))
```
- **Purpose**: Withdraw unused funds from student account
- **Parameters**: `amount`: Amount to withdraw in microSTX

#### For Tutors

##### `record-session-hours`
```clarity
(record-session-hours (teaching-duration uint))
```
- **Purpose**: Log teaching hours for payment
- **Parameters**: `teaching-duration`: Number of hours taught
- **Returns**: Lesson ID for the recorded session
- **Restrictions**: Must be registered tutor with active status

### Read-Only Functions

##### `get-tutor-details`
```clarity
(get-tutor-details (tutor principal))
```
- **Returns**: Complete tutor information including earnings and status

##### `get-session-record`
```clarity
(get-session-record (tutor principal) (lesson-id uint))
```
- **Returns**: Details of a specific tutoring session

##### `get-student-balance`
```clarity
(get-student-balance (student principal))
```
- **Returns**: Current account balance for a student

##### `is-system-enabled`
```clarity
(is-system-enabled)
```
- **Returns**: Whether the platform is currently operational

##### `calculate-session-cost`
```clarity
(calculate-session-cost (session-fee uint) (teaching-duration uint))
```
- **Returns**: Total cost for a session (fee × duration)

## Usage Examples

### Example 1: Student Enrolls a Tutor

```clarity
;; Student enrolls tutor with 50 STX per hour rate
(contract-call? .tutoring-platform enroll-tutor 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u50000000)
```

### Example 2: Student Funds Account

```clarity
;; Student adds 500 STX to their account
(contract-call? .tutoring-platform fund-student-account u500000000)
```

### Example 3: Tutor Records Session

```clarity
;; Tutor records 2 hours of teaching
(contract-call? .tutoring-platform record-session-hours u2)
```

### Example 4: Student Pays Tutor

```clarity
;; Student compensates tutor for lesson ID 1
(contract-call? .tutoring-platform compensate-tutor 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 300 | `err-owner-access-only` | Function restricted to platform owner |
| 301 | `err-tutor-not-registered` | Tutor not found or system disabled |
| 302 | `err-permission-denied` | Caller lacks permission for this action |
| 303 | `err-invalid-fee` | Fee must be greater than zero |
| 304 | `err-wallet-insufficient` | Insufficient balance for transaction |
| 305 | `err-record-exists` | Record already exists or payment processed |
| 306 | `err-session-duration-invalid` | Session duration must be > 0 |
| 307 | `err-payment-error` | Payment processing failed |

## Security Features

### Access Control
- Students can only manage their enrolled tutors
- Tutors can only record sessions for themselves
- Platform owner has emergency shutdown capabilities

### Payment Security
- Funds are held in contract until explicitly released
- Double-spending prevention for session payments
- Automatic balance validation before payments

### System Controls
- Emergency pause functionality
- Tutor status management
- Input validation on all parameters

## Best Practices

### For Students
1. **Fund Adequately**: Ensure sufficient balance before tutoring sessions
2. **Monitor Sessions**: Regularly check and pay for completed sessions
3. **Rate Management**: Set appropriate rates based on tutor expertise
4. **Security**: Keep your private keys secure

### For Tutors
1. **Accurate Logging**: Record hours immediately after sessions
2. **Communication**: Coordinate with students about session schedules
3. **Status Awareness**: Check if you're active before recording sessions

## Deployment

To deploy this contract:

1. Compile the contract using Clarinet
2. Deploy to Stacks testnet/mainnet
3. Initialize with appropriate parameters
4. Test all functions before production use

## Contributing

When contributing to this project:

1. Follow Clarity best practices
2. Add comprehensive tests for new features
3. Update documentation for any changes
4. Ensure backward compatibility when possible