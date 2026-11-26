
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'models/product.dart';

const String apiUrl = 'http://192.168.18.18:8000/api/product';

void main() {
  runApp(MaterialApp(
    title: 'Daftar Produk',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      useMaterial3: true,
    ),
    home: const ProductListPage(),
  ));
}

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  late Future<List<Product>> products;

  final nameInput = TextEditingController();
  final priceInput = TextEditingController();

  @override
  void initState() {
    super.initState();
    products = fetchProduct();
  }

  @override
  void dispose() {
    nameInput.dispose();
    priceInput.dispose();
    super.dispose();
  }

  // Mengambil data produk (GET)
  Future<List<Product>> fetchProduct() async {
    final res = await http.get(Uri.parse(apiUrl));

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      final List<dynamic> list = body['list'];

      return list
          .map((item) => Product.fromJson(item))
          .toList();
    } else {
      throw Exception('Gagal mengambil data produk');
    }
  }

  // Menambahkan produk (POST)
  Future<Map<String, dynamic>> addProduct(
      String name, String price) async {
    final res = await http.post(
      Uri.parse(apiUrl),
      headers: {
        'Accept': 'application/json',
      },
      body: {
        'name': name,
        'price': price,
      },
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception('Gagal menambahkan produk: ${res.body}');
    }
  }

  // Format harga Rupiah
  String formatRupiah(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $formatted';
  }

  // Dialog tambah produk
  void showAddProductDialog() {
    nameInput.clear();
    priceInput.clear();

    bool isSaving = false;
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add New Product'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameInput,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      hintText: 'Product name',
                    ),
                  ),
                  TextField(
                    controller: priceInput,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Price',
                      hintText: 'Price',
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameInput.text.trim();
                          final price = priceInput.text.trim();

                          if (name.length < 4 ||
                              int.tryParse(price) == null ||
                              int.parse(price) < 1000000) {
                            setDialogState(() {
                              errorMessage =
                                  'Nama minimal 4 karakter dan harga minimal Rp1.000.000.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                            errorMessage = null;
                          });

                          try {
                            final res = await addProduct(name, price);

                            if (res['error'] == false) {
                              if (!mounted || !dialogContext.mounted) return;

                              final messenger = ScaffoldMessenger.of(context);

                              Navigator.pop(dialogContext);

                              setState(() {
                                products = fetchProduct();
                              });

                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(res['message']),
                                ),
                              );
                            } else {
                              setDialogState(() {
                                isSaving = false;
                                errorMessage = res['message'] ??
                                    'Gagal menambahkan produk';
                              });
                            }
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                              errorMessage = e.toString();
                            });
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Daftar Produk'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                products = fetchProduct();
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<Product>>(
          future: products,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Error: ${snapshot.error}'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          products = fetchProduct();
                        });
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              );
            }

            final productList = snapshot.data ?? [];

            if (productList.isEmpty) {
              return const Center(
                child: Text('Belum ada data produk.'),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  products = fetchProduct();
                });
                await products;
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: productList.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final product = productList[index];

                  return Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text('${product.id}'),
                      ),
                      title: Text(
                        product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(formatRupiah(product.price)),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddProductDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}