# 🌱 Waste Management Incentive System

> A blockchain-based smart contract system that incentivizes proper waste disposal through token rewards! 🎯

## 📋 Overview

The Waste Management Incentive System is a Clarity smart contract built for the Stacks blockchain that encourages environmental responsibility by rewarding users with tokens for reporting and properly disposing of waste. The system creates a gamified approach to waste management, promoting community involvement in keeping our environment clean.

## ✨ Features

### 🏆 Core Functionality
- **User Registration**: Citizens can register to participate in the waste management program
- **Waste Reporting**: Users can report waste disposal activities with location and waste type details
- **Reward System**: Earn tokens based on the type and amount of waste properly disposed
- **Verification Process**: Admin verification ensures legitimate reports before rewards are distributed
- **Token Transfer**: Users can transfer earned tokens to others
- **Multiple Waste Types**: Support for plastic, paper, glass, metal, and organic waste with different reward multipliers

### 🎮 Gamification Elements
- **Reputation Scores**: Build your environmental reputation through consistent participation
- **Multiplier System**: Different waste types have different reward multipliers (Metal: 4x, Glass: 3x, Plastic: 2x)
- **Location Tracking**: Monitor waste disposal across different areas (parks, streets, beaches, schools, offices)
- **Progress Tracking**: View personal statistics and community-wide impact

## 🛠️ Technical Specifications

### Smart Contract Details
- **Language**: Clarity
- **Blockchain**: Stacks
- **Token**: Fungible token (`waste-token`)
- **Version**: Clarity 3.0
- **Contract Size**: 286 lines of code

### Data Structures
- **Users Map**: Stores user registration status, statistics, and reputation
- **Waste Reports Map**: Contains all waste disposal reports with verification status
- **Waste Types Map**: Defines supported waste categories and their reward multipliers
- **Locations Map**: Tracks active disposal locations and report counts

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for mainnet deployment

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-username/Waste-Management-Incentive-System.git
   cd Waste-Management-Incentive-System
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Check contract syntax**
   ```bash
   clarinet check
   ```

4. **Run tests**
   ```bash
   npm test
   ```

## 📖 Usage Guide

### For Users 👤

#### 1. Register as a User
```clarity
(contract-call? .waste-management-incentive-system register-user)
```

#### 2. Report Waste Disposal
```clarity
(contract-call? .waste-management-incentive-system 
  report-waste-disposal "plastic" u5 "park")
```
Parameters:
- `waste-type`: "plastic", "paper", "glass", "metal", or "organic"
- `amount`: Quantity in units
- `location`: "park", "street", "beach", "school", or "office"

#### 3. Check Your Balance
```clarity
(contract-call? .waste-management-incentive-system 
  get-token-balance 'YOUR-PRINCIPAL-ADDRESS)
```

#### 4. View Your Profile
```clarity
(contract-call? .waste-management-incentive-system 
  get-user-info 'YOUR-PRINCIPAL-ADDRESS)
```

### For Administrators 👨‍💼

#### 1. Verify Waste Reports
```clarity
(contract-call? .waste-management-incentive-system verify-report u1)
```

#### 2. Add New Waste Types
```clarity
(contract-call? .waste-management-incentive-system 
  add-waste-type "electronic" u5)
```

#### 3. Add New Locations
```clarity
(contract-call? .waste-management-incentive-system 
  add-location "shopping-mall")
```

#### 4. Adjust Reward Rate
```clarity
(contract-call? .waste-management-incentive-system set-reward-rate u15)
```

## 💰 Reward System

### Base Calculation
```
Reward = Amount × Base Rate × Waste Type Multiplier
```

### Waste Type Multipliers
| Waste Type | Multiplier | Example Reward (5 units, rate=10) |
|------------|------------|------------------------------------|
| 🥤 Plastic | 2x         | 100 tokens                        |
| 📄 Paper   | 1x         | 50 tokens                         |
| 🍶 Glass   | 3x         | 150 tokens                        |
| 🔧 Metal   | 4x         | 200 tokens                        |
| 🍎 Organic | 1x         | 50 tokens                         |

### Current Settings
- **Base Reward Rate**: 10 tokens per unit
- **Default Locations**: Park, Street, Beach, School, Office
- **Token Symbol**: waste-token

## 📊 Contract Statistics

### View System Stats
```clarity
(contract-call? .waste-management-incentive-system get-contract-stats)
```

Returns:
- Total registered users
- Total waste collected (units)
- Next report ID
- Current reward rate

## 🔐 Security Features

- **Owner-only Functions**: Critical admin functions restricted to contract deployer
- **Input Validation**: All user inputs are validated before processing
- **Double-spending Prevention**: Claims can only be made once per verified report
- **Type Safety**: Strong typing prevents runtime errors

## 🧪 Testing

Run the comprehensive test suite:

```bash
npm test
```

The tests cover:
- User registration and validation
- Waste reporting workflows
- Reward calculation accuracy
- Admin function security
- Edge cases and error handling



## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🌍 Environmental Impact

By participating in this system, you're contributing to:
- 🌊 Cleaner oceans and waterways
- 🏞️ Preserved natural habitats
- ♻️ Increased recycling rates
- 🏘️ Cleaner communities
- 🌱 A sustainable future for all



**🚀 Together, let's make the world cleaner, one token at a time!** 🌍✨


