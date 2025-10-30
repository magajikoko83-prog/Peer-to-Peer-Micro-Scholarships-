# 🎓 Peer-to-Peer Micro-Scholarships

A decentralized scholarship platform built on Stacks blockchain that enables individuals and organizations to sponsor students with micro-scholarships. Funds are securely locked in smart contracts and released only upon verified proof of course completion.

## ✨ Features

- 💰 **Secure Fund Escrow**: Scholarship funds are locked in smart contracts until completion
- 🎯 **Targeted Sponsorship**: Sponsors can create scholarships with specific requirements
- 📝 **Student Applications**: Students can apply with personal statements
- ✅ **Proof Verification**: Built-in system for verifying course completion
- 🔄 **Automatic Refunds**: Sponsors get refunds if deadlines aren't met
- 💸 **Low Platform Fees**: Minimal fees to maintain the platform (2.5% default)

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) (for testing)
- STX tokens for transactions

### Installation

```bash
git clone https://github.com/your-username/Peer-to-Peer-Micro-Scholarships
cd Peer-to-Peer-Micro-Scholarships
clarinet check
```

## 📋 Usage Guide

### For Sponsors 💼

#### 1. Create a Scholarship

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships create-scholarship
  "Web Development Bootcamp"                    ;; title
  "Complete a 12-week web development course"   ;; description  
  u1000000                                      ;; amount (1 STX = 1,000,000 microSTX)
  u144000                                       ;; application deadline (block height)
  u288000                                       ;; completion deadline (block height)
  "Certificate of completion + portfolio URL"   ;; required proof
)
```

#### 2. Approve Applications

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships approve-application u1)
```

#### 3. Verify Completion & Release Funds

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships verify-completion u1)
```

#### 4. Request Refund (if needed)

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships request-refund u1)
```

### For Students 🎒

#### 1. Apply for Scholarships

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships apply-for-scholarship
  u1                                           ;; scholarship-id
  "I am passionate about web development..."   ;; personal statement
)
```

#### 2. Submit Completion Proof

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships submit-completion-proof
  u1                                          ;; application-id
  "Certificate URL: https://... Portfolio: https://..." ;; proof data
)
```

## 🔍 Query Functions

### Check Scholarship Details

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships get-scholarship u1)
```

### View Your Applications

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships get-user-applications 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Calculate Payout Amount

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships calculate-payout u1000000)
```

## 📊 Smart Contract Architecture

### Data Structures

- **Scholarships**: Core scholarship information and funding
- **Applications**: Student applications and status tracking  
- **Completion Proofs**: Evidence of course completion
- **User Mappings**: Track user's scholarships and applications

### Key Functions

| Function | Purpose | Access |
|----------|---------|--------|
| `create-scholarship` | Create new scholarship opportunity | Anyone |
| `apply-for-scholarship` | Apply for existing scholarship | Students |
| `approve-application` | Select scholarship recipient | Sponsors only |
| `submit-completion-proof` | Provide completion evidence | Recipients only |
| `verify-completion` | Verify and release funds | Sponsors only |
| `request-refund` | Get refund for expired scholarships | Sponsors only |

## 🏗️ Contract States & Flow

```
SCHOLARSHIP LIFECYCLE:
Active → Awarded → Completed ✅
  ↓         ↓         ↓
Expired → Expired → Refunded
```

## ⚙️ Configuration

### Platform Fee

Default fee is 2.5% (250 basis points). Only contract owner can update:

```clarity
(contract-call? .Peer-to-Peer-Micro-Scholarships update-platform-fee u300) ;; 3%
```

### Block Height Calculations

- 1 day ≈ 144 blocks
- 1 week ≈ 1,008 blocks  
- 1 month ≈ 4,320 blocks

## 🧪 Testing

Run the test suite:

```bash
clarinet test
```

## 🛡️ Security Features

- ✅ **Access Control**: Function-level permissions
- ✅ **Input Validation**: Comprehensive parameter checking
- ✅ **State Management**: Atomic state transitions
- ✅ **Deadline Enforcement**: Time-based constraints
- ✅ **Fund Protection**: Secure escrow mechanism

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🎯 Roadmap

- [ ] Multi-signature scholarship approval
- [ ] Reputation system for students and sponsors
- [ ] Integration with external learning platforms
- [ ] Mobile-friendly interface
- [ ] Support for multiple cryptocurrencies

## 📞 Support

Need help? Open an issue or reach out:

- 📧 Email: support@scholarships.com
- 💬 Discord: [Join our community](https://discord.gg/scholarships)
- 📖 Docs: [Full documentation](https://docs.scholarships.com)

---

Made with ❤️ for the future of education
