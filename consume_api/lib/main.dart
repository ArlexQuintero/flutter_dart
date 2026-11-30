import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Home(),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List users = [];
  List filteredUsers = [];
  final String url = 'https://ws-public.interpol.int/notices/v1/red';

  @override
  void initState() {
    super.initState();
    getUsers();
  }

  Future<void> getUsers() async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        users = data['_embedded']?['notices'] ?? [];
        filteredUsers = users;
      });
    }
  }

  void filterSearch(String query) {
    setState(() {
      filteredUsers = users.where((u) {
        final fullName = "${u['forename'] ?? ''} ${u['name'] ?? ''}".toLowerCase();
        return fullName.contains(query.toLowerCase());
      }).toList();
    });
  }

  String calculateAge(String? dob) {
    if (dob == null || dob.isEmpty) return 'No disponible';
    try {
      final birthDate = DateTime.parse(dob.replaceAll('/', '-'));
      final age = DateTime.now().year - birthDate.year;
      return '$age años';
    } catch (_) {
      return dob;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios API'),
      ),
      body: Column(
        children: [
          // Buscador por nombre
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: TextField(
              onChanged: filterSearch,
              decoration: const InputDecoration(
                labelText: 'Buscar por nombre',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          // Lista de resultados en ventanas (Cards)
          Expanded(
            child: ListView.builder(
              itemCount: filteredUsers.length,
              itemBuilder: (context, index) {
                final user = filteredUsers[index];
                final photoUrl = user['_links']?['thumbnail']?['href'];
                final fullName = "${user['forename'] ?? ''} ${user['name'] ?? ''}".trim();
                final age = calculateAge(user['date_of_birth']);
                final nationality = (user['nationalities'] as List?)?.join(', ') ?? 'N/A';

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Row(
                      children: [
                        // Foto
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: photoUrl != null
                              ? Image.network(
                                  photoUrl,
                                  width: 60,
                                  height: 70,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.person, size: 50),
                                )
                              : const Icon(Icons.person, size: 50),
                        ),
                        const SizedBox(width: 12),
                        // Nombre completo, edad y nacionalidad
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fullName.isEmpty ? 'Sin nombre' : fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text('Edad: $age'),
                              Text('Nacionalidad: $nationality'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
