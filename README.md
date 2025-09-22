# 📚 Peer-to-Peer Community Tutoring Marketplace

A decentralized tutoring marketplace built on the Stacks blockchain that connects students with tutors in a trustless, transparent environment.

## 🌟 Features

- **👨‍🏫 Tutor Registration**: Educators can register their profiles with subjects and hourly rates
- **📅 Session Booking**: Students can book tutoring sessions and pay upfront using STX
- **💰 Escrow System**: Payments are held in escrow until sessions are completed
- **⭐ Rating System**: Students can rate tutors and leave reviews after sessions
- **⚖️ Dispute Resolution**: Built-in dispute system for handling conflicts
- **💳 Wallet Management**: Deposit and withdraw funds with secure balance tracking
- **📊 Platform Fees**: Sustainable 2.5% platform fee structure

## 🏗️ Smart Contract Architecture

### Core Data Structures

- **Tutors**: Store tutor profiles, subjects, rates, and ratings
- **Sessions**: Track tutoring sessions from booking to completion
- **Disputes**: Handle conflicts between tutors and students
- **User Balances**: Manage internal wallet balances for all users

### Key Functions

#### 📝 For Tutors
- `register-tutor`: Register as a tutor with name, subject, and hourly rate
- `update-tutor-rate`: Modify your hourly rate
- `complete-session`: Mark a booked session as completed to receive payment
- `toggle-tutor-status`: Enable/disable availability

#### 🎓 For Students
- `book-session`: Book a tutoring session with a specific tutor
- `rate-session`: Rate completed sessions and leave reviews
- `create-dispute`: File a dispute for problematic sessions

#### 💼 For Everyone
- `deposit-funds`: Add STX to your marketplace balance
- `withdraw-funds`: Withdraw available balance to your wallet

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/stacks/clarinet) installed
- [Node.js](https://nodejs.org/) for testing
- Stacks wallet for interactions

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/yourusername/Peer-to-Peer-Community-Tutoring-Marketplace.git
cd Peer-to-Peer-Community-Tutoring-Marketplace
```

2. **Check contract syntax**
```bash
clarinet check
```

3. **Run tests**
```bash
npm install
npm test
```

## 💡 Usage Examples

### Becoming a Tutor

```clarity
;; Register as a math tutor charging 1000000 µSTX per hour
(contract-call? .Peer-to-Peer-Community-Tutoring-Marketplace register-tutor "Alice Smith" "Mathematics" u1000000)
```

### Booking a Session

```clarity
;; First deposit funds
(contract-call? .Peer-to-Peer-Community-Tutoring-Marketplace deposit-funds u2000000)

;; Book a 2-hour session with tutor ID 1
(contract-call? .Peer-to-Peer-Community-Tutoring-Marketplace book-session u1 u2)
```

### Completing a Session

```clarity
;; Tutor marks session as completed
(contract-call? .Peer-to-Peer-Community-Tutoring-Marketplace complete-session u1)

;; Student rates the session
(contract-call? .Peer-to-Peer-Community-Tutoring-Marketplace rate-session u1 u5 "Excellent tutor!")
```

## 🔍 Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|---------|
| `register-tutor` | Register as a new tutor | Anyone |
| `update-tutor-rate` | Update hourly rate | Tutor only |
| `book-session` | Book a tutoring session | Students |
| `complete-session` | Mark session complete | Tutor only |
| `rate-session` | Rate completed session | Student only |
| `create-dispute` | File a dispute | Tutor/Student |
| `resolve-dispute` | Resolve disputes | Contract owner |
| `deposit-funds` | Add STX to balance | Anyone |
| `withdraw-funds` | Withdraw available balance | Anyone |
| `toggle-tutor-status` | Enable/disable availability | Tutor only |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-tutor` | Get tutor information by ID |
| `get-tutor-by-owner` | Get tutor info by owner address |
| `get-session` | Get session details |
| `get-dispute` | Get dispute information |
| `get-user-balance` | Check user's balance |
| `get-platform-fee-rate` | Current platform fee (2.5%) |
| `get-next-ids` | Next available IDs |

## ⚡ Key Benefits

- **🔒 Trustless**: No need to trust individual parties
- **💎 Transparent**: All transactions on public blockchain  
- **⚖️ Fair**: Built-in dispute resolution system
- **💰 Economical**: Low 2.5% platform fee
- **🌍 Global**: Accessible to anyone with internet
- **🔄 Decentralized**: No single point of failure

## 🛡️ Security Features

- ✅ Input validation for all parameters
- ✅ Authorization checks for sensitive operations  
- ✅ Balance verification before transactions
- ✅ Session state management
- ✅ Escrow-based payment system
- ✅ Dispute handling mechanism

## 📊 Platform Economics

- **Platform Fee**: 2.5% (250 basis points) on all completed sessions
- **Payment Flow**: Student pays upfront → Escrow → Tutor receives after completion
- **Dispute Resolution**: Manual resolution by contract owner

## 🧪 Testing

Run the test suite to verify contract functionality:

```bash
npm test
```

Tests cover:
- Tutor registration and management
- Session booking and completion flow
- Payment escrow system
- Rating and review system
- Dispute creation and resolution
- Balance management

## 🚀 Deployment

1. **Local Development**
```bash
clarinet console
```

2. **Testnet Deployment**
```bash
clarinet deploy --testnet
```

3. **Mainnet Deployment**
```bash
clarinet deploy --mainnet
```

## 📈 Future Enhancements

- 🔄 Automatic refund system for cancelled sessions
- 📱 Mobile app integration
- 🏆 Tutor certification system
- 🎯 Subject-specific marketplaces
- 📝 Advanced matching algorithms
- 💬 Built-in messaging system


## 📄 License

This project is licensed under the MIT License


