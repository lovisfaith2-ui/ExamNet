## Overview

ExamNet is a decentralized exam verification system built on the Stacks blockchain using Clarity smart contracts. The system allows educational institutions to validate and store test results on-chain, providing immutable proof of academic achievements and preventing fraud.

## Features

### Core Functionality
- **Exam Registration**: Educational institutions can register new exams with unique identifiers
- **Student Enrollment**: Students can enroll in registered exams with secure verification
- **Result Submission**: Authorized instructors can submit exam results with grades and verification
- **Result Verification**: Anyone can verify the authenticity of exam results on-chain
- **Certificate Generation**: Generate tamper-proof certificates for passed exams
- **Institution Management**: Manage authorized educational institutions and instructors

### Security Features
- **Access Control**: Only authorized institutions and instructors can submit results
- **Immutable Records**: All exam data and results are permanently stored on-chain
- **Fraud Prevention**: Cryptographic verification prevents result tampering
- **Time-locked Results**: Results can only be submitted within specified time windows

## Smart Contract Architecture

### Main Contract: `exam-verification.clar`

#### Data Structures
- **Institutions**: Manages authorized educational institutions
- **Exams**: Stores exam metadata and requirements
- **Students**: Tracks student enrollments and achievements
- **Results**: Immutable storage of exam results and grades
- **Certificates**: Digital certificates with verification codes

#### Key Functions
- `register-institution`: Add new authorized institution
- `create-exam`: Register new exam with metadata
- `enroll-student`: Enroll student in specific exam
- `submit-result`: Submit verified exam result
- `get-result`: Retrieve exam result with verification
- `issue-certificate`: Generate digital certificate
- `verify-certificate`: Validate certificate authenticity

## Installation & Setup

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js (for testing)
- Git

### Local Development
```bash
# Clone the repository
git clone <repository-url>
cd ExamNet

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test

# Start local blockchain
clarinet integrate
```

## Usage Examples

### Register Institution
```clarity
(register-institution 
  "University of Blockchain" 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX0RZS1B1STAR)
```

### Create Exam
```clarity
(create-exam 
  "CS101-MIDTERM" 
  "Computer Science 101 Midterm Exam" 
  u100 ;; max score
  u7200) ;; 2 hour time limit
```

### Submit Result
```clarity
(submit-result 
  "CS101-MIDTERM" 
  'SP2STUDENT123... 
  u85 ;; score
  true) ;; passed
```

## Contract Functions Reference

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `register-institution` | Register new educational institution | name, principal |
| `create-exam` | Create new exam entry | exam-id, title, max-score, time-limit |
| `enroll-student` | Enroll student in exam | exam-id, student-principal |
| `submit-result` | Submit exam result | exam-id, student, score, passed |
| `issue-certificate` | Generate certificate | exam-id, student |
| `get-result` | Get exam result | exam-id, student |
| `verify-certificate` | Verify certificate | certificate-id |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-exam-details` | Get exam information | Exam metadata |
| `get-student-enrollment` | Check enrollment status | Enrollment data |
| `get-institution-info` | Get institution details | Institution info |
| `is-authorized-instructor` | Check instructor authorization | Boolean |

## Testing

The project includes comprehensive tests covering:
- Institution registration and management
- Exam creation and validation
- Student enrollment processes
- Result submission and verification
- Certificate generation and validation
- Error handling and edge cases

Run tests with:
```bash
npm test
```

## Security Considerations

- All sensitive operations require proper authorization
- Results are immutable once submitted
- Time-based restrictions prevent late submissions
- Cryptographic verification ensures data integrity
- Access control prevents unauthorized modifications

## Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Contact

For questions or support, please open an issue in the repository.

---

**ExamNet** - Securing Academic Achievement on the Blockchain 🎓