# BudgetGuru

BudgetGuru is a comprehensive Flutter-based personal finance management app designed to help users track their income, expenses, group expenses, loans, and view spending statistics. The app provides an intuitive interface for managing financial data with features like transaction tracking, category-based spending analysis, and group expense splitting.

## Features

### Core Functionality
- **Transaction Management**: Add, view, and delete income and expense transactions with categories
- **Group Expenses**: Split expenses among multiple people with automatic balance calculations
- **Loan Tracking**: Track money lent to others with due dates and overdue notifications
- **Spending Statistics**: Visualize spending patterns with pie charts and bar graphs
- **Profile Management**: Store and edit personal information including salary and age

### Key Pages
- **Home Page**: Dashboard showing total money, money spent, and today's transactions
- **Transactions Page**: Complete list of all transactions with filtering by category and date
- **Group Expense Page**: Manage shared expenses and view member balances
- **Loan Page**: Track loans given with due dates
- **Stats Page**: Visual analytics of spending categories and overall financial overview
- **Profile Page**: User profile management and app reset functionality

## Technical Architecture

### Database Schema
The app uses SQLite for local data storage with the following tables:
- **users**: Stores user profile information (name, email, age, salary, initial money, group members)
- **transactions**: Records all income and expense transactions (description, amount, date, type, category)
- **group_expenses**: Manages shared expenses (description, amount, members, paidBy, date)
- **loans**: Tracks loans given (person, amount, dueDate, date)

### Dependencies
- **Flutter**: UI framework
- **sqflite**: SQLite database management
- **path_provider**: File system access for database storage
- **fl_chart**: Chart visualization for statistics
- **shared_preferences**: Theme persistence

### Project Structure
```
lib/
├── main.dart                 # App entry point and routing
├── database_helper.dart      # Database operations and schema
├── pages/
│   ├── home_page.dart        # Main dashboard
│   ├── transactions_page.dart # Transaction list and filtering
│   ├── group_expense_page.dart # Group expense management
│   ├── loan_page.dart        # Loan tracking
│   ├── stats_page.dart       # Statistics and charts
│   ├── profile_page.dart     # User profile
│   ├── login_page.dart       # Authentication (placeholder)
│   └── signup_page.dart      # Registration (placeholder)
└── widgets/
    └── custom_app_bar.dart   # Reusable app bar component
```

## Installation and Setup

### Prerequisites
- Flutter SDK (^3.9.2)
- Dart SDK
- Android Studio or VS Code with Flutter extensions

### Installation Steps
1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd budgetguru
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

### Building for Production
- **Android APK**: `flutter build apk --release`
- **iOS**: `flutter build ios --release`
- **Web**: `flutter build web --release`

## Usage Guide

### Getting Started
1. Launch the app - it starts on the home page
2. Set your initial total money by tapping the edit icon on the "Total Money" card
3. Add transactions using the floating action button (+)
4. Navigate through different sections using the drawer menu

### Managing Transactions
- **Adding Transactions**: Tap the + button, select category, enter amount, choose expense/income
- **Viewing Transactions**: Use "View All Transactions" button or navigate to Transactions page
- **Filtering**: Use the filter icon on Transactions page to filter by category and date

### Group Expenses
- **Adding Members**: Use the + icon next to "Members" to add group members
- **Adding Expenses**: Tap the + button, select category, amount, who paid, and split among members
- **Viewing Balances**: Scroll down to see individual member balances

### Loans
- **Adding Loans**: Navigate to Loans page, tap +, enter person name, amount, and due date
- **Tracking**: View all loans with due dates; overdue loans show warning icons

### Statistics
- **Overview**: Pie chart showing remaining vs spent money
- **Categories**: Bar chart of spending by category with rotated labels for readability

### Profile and Settings
- **Edit Profile**: Tap edit icon to update name, email, age, salary
- **Reset App**: Use the "Reset App" option in drawer to clear all data
- **Theme Toggle**: Switch between light and dark themes

## Database Operations

### Key Methods in DatabaseHelper
- `getTotalMoney()`: Calculates total money considering initial amount, income, expenses, and group membership
- `getTotalSpent()`: Sums all expense transactions
- `insertTransaction()`: Adds new income/expense
- `getGroupExpenses()`: Retrieves shared expenses
- `getLoans()`: Retrieves loan records
- `getUser()`: Fetches user profile data

### Data Persistence
- All data is stored locally using SQLite
- Theme preferences saved using SharedPreferences
- Database automatically upgrades schema on version changes

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature-name`
3. Make changes and test thoroughly
4. Commit changes: `git commit -am 'Add feature'`
5. Push to branch: `git push origin feature-name`
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support or questions, please open an issue on the GitHub repository.
