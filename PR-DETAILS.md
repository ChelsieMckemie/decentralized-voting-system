## Overview

This PR introduces the voter-registry smart contract for a secure and transparent decentralized voting system. The contract provides comprehensive voter management with cryptographic verification and tamper-proof recording.

## What's New

### Voter Registry Contract

A complete Clarity smart contract managing voter registration, eligibility verification, and authentication with double-vote prevention.

**Key Features:**
- **Voter Registration**: Self-service registration with verification hash submission
- **Multi-Status Management**: Pending, approved, rejected, and suspended voter states
- **Eligibility Verification**: Configurable eligibility scores for voter qualification
- **Election Management**: Create and manage multiple elections with custom parameters
- **Vote Recording**: Tamper-proof on-chain vote recording with cryptographic hashing
- **Double-Vote Prevention**: Ensures one vote per voter per election
- **Privacy Protection**: Maintains voter privacy while ensuring transparent results

## Implementation Details

### Data Structures

**Voters Map:**
- Stores registration timestamp, status, verification hash, eligibility score, and last update
- Indexed by principal address for efficient lookup

**Voting Records Map:**
- Tracks votes by voter and election ID combination
- Includes vote timestamp and vote hash for verification

**Elections Map:**
- Manages election metadata including creation time, active status, vote count, and minimum eligibility

### Public Functions

1. **register-voter**: Allow users to register with verification hash
2. **approve-voter**: Admin function to approve pending registrations
3. **reject-voter**: Admin function to reject registrations
4. **suspend-voter**: Admin function to suspend active voters
5. **create-election**: Admin function to create new elections
6. **close-election**: Admin function to close active elections
7. **record-vote**: Allow eligible voters to cast votes
8. **toggle-registration**: Admin function to open/close registration
9. **update-verification-hash**: Allow voters to update their credentials

### Read-Only Functions

- **get-voter-info**: Retrieve complete voter information
- **is-registered**: Check if address is registered
- **is-eligible**: Check if voter is approved
- **has-voted**: Check if voter voted in specific election
- **get-total-registered**: Get count of registered voters
- **get-total-approved**: Get count of approved voters
- **get-registration-status**: Check if registration is open
- **get-election-info**: Retrieve election details
- **get-voting-record**: Get specific voting record

## Security Considerations

- Only contract owner can approve/reject voters and manage elections
- Voters can only update their own verification hashes
- Double-voting is prevented through on-chain tracking
- All operations are validated with comprehensive error handling
- Uses Clarity's decidable nature to prevent common vulnerabilities

## Testing

Contract passes `clarinet check` with only standard warnings about unchecked data, which is expected for user inputs in Clarity contracts.

## Contract Stats

- **Total Lines**: 346
- **Public Functions**: 9
- **Read-Only Functions**: 9
- **Data Maps**: 3
- **Error Codes**: 9

## Use Cases

- Civic elections with voter eligibility requirements
- Corporate governance with shareholder verification
- DAO voting with membership credentials
- Community decision-making with verified participants
- Academic institution elections with student/faculty verification

## Future Enhancements

Potential additions could include:
- Weighted voting based on eligibility scores
- Delegation mechanisms
- Time-locked voting periods
- Result tallying functions
- Batch voter approval

## Technical Notes

- Contract uses `stacks-block-height` for timestamp tracking
- Verification hashes are 32-byte buffers for cryptographic compatibility
- Status codes use uint constants for gas efficiency
- Maps are used instead of lists for O(1) lookup performance
