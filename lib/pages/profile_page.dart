import 'package:flutter/material.dart';
import '../database_helper.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final dbHelper = DatabaseHelper();
  late Map<String, dynamic> user;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final rawUser = await dbHelper.getUser(1) ?? {
      'name': 'John Doe',
      'email': 'example@email.com',
      'age': 25,
      'salary': 0.0,
    };
    setState(() {
      user = Map<String, dynamic>.from(rawUser);
      user['name'] = user['name'] ?? 'John Doe';
      user['email'] = user['email'] ?? 'example@email.com';
      user['age'] = user['age'] ?? 25;
      user['salary'] = user['salary'] ?? 0.0;
    });
  }

  Future<void> _saveUser() async {
    try {
      if (user['id'] == null) {
        await dbHelper.insertUser(user);
      } else {
        await dbHelper.updateUser(user['id'], user);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
    } catch (e) {
      debugPrint('❌ Error saving user data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error updating profile.')),
      );
    }
  }

  void _showEditProfileDialog() {
    String name = user['name'];
    String email = user['email'];
    int age = user['age'];
    double salary = user['salary'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: const Text('Edit Profile'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Name'),
                  controller: TextEditingController(text: name),
                  onChanged: (val) => name = val,
                ),
                TextField(
                  decoration: const InputDecoration(labelText: 'Email'),
                  controller: TextEditingController(text: email),
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (val) => email = val,
                ),
                TextField(
                  decoration: const InputDecoration(labelText: 'Age'),
                  controller: TextEditingController(text: age.toString()),
                  keyboardType: TextInputType.number,
                  onChanged: (val) => age = int.tryParse(val) ?? age,
                ),
                TextField(
                  decoration: const InputDecoration(labelText: 'Salary'),
                  controller: TextEditingController(text: salary.toString()),
                  keyboardType: TextInputType.number,
                  onChanged: (val) => salary = double.tryParse(val) ?? salary,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    user['name'] = name;
                    user['email'] = email;
                    user['age'] = age;
                    user['salary'] = salary;
                  });
                  _saveUser();
                  Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _showEditProfileDialog,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 60,
              backgroundColor: Colors.green,
              child: Icon(Icons.person, color: Colors.white, size: 70),
            ),
            const SizedBox(height: 20),
            Text(user['name'],
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(user['email'], style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text('Age: ${user['age']}', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text('Salary: \$${user['salary'].toStringAsFixed(2)}', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              icon: const Icon(Icons.login),
              label: const Text('Login'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                await dbHelper.deleteUser(1);
                Navigator.pushReplacementNamed(context, '/login');
              },
            ),
          ],
        ),
      ),
    );
  }
}
