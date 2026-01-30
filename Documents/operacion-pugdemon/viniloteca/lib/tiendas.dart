import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:viniloteca/custom_app_bar.dart';
import 'package:viniloteca/InfoTiendaScreen.dart';

class Store {
  final int id;
  final String nombre;
  final String localizacion;
  final String descripcion;
  final String imagePath;
  final double rating;
  final List<String> tags;

  Store({
    required this.id,
    required this.nombre,
    required this.localizacion,
    required this.descripcion,
    required this.imagePath,
    this.rating = 0.0,
    this.tags = const [],
  });

  factory Store.fromJson(Map<String, dynamic> json) {
    // Soportar ambas estructuras de datos (móvil y ordenador)
    final tagsData = json['tags'] ?? json['etiquetas'] ?? "";
    List<String> tagsList = [];
    if (tagsData is List) {
      tagsList = (tagsData).map((e) => e.toString()).toList();
    } else if (tagsData is String && tagsData.isNotEmpty) {
      tagsList = tagsData.split(',').map((e) => e.trim()).toList();
    }
    
    return Store(
      id: json['id_tienda'] ?? json['id'] ?? 0,
      nombre: json['nombre'] ?? json['title'] ?? 'Sin nombre',
      localizacion: json['localizacion'] ?? json['location'] ?? "Ubicación desconocida",
      descripcion: json['descripcion'] ?? json['description'] ?? "",
      imagePath: json['ruta_foto'] ?? json['imagePath'] ?? "http://localhost:3000/uploads/logo.png",
      rating: (json['valoracion_media'] ?? json['rating'] ?? 0).toDouble(),
      tags: tagsList,
    );
  }
}

class TiendasScreen extends StatefulWidget {
  final String? nombreUsuario;
  final int? userId;
  final String? userToken;
  final String? userImageUrl;

  const TiendasScreen({
    super.key,
    this.nombreUsuario,
    this.userId,
    this.userToken,
    this.userImageUrl,
  });

  @override
  State<TiendasScreen> createState() => _TiendasScreenState();
}

class _TiendasScreenState extends State<TiendasScreen> {
  List<Store> _allStores = [];
  List<Store> _filteredStores = []; // Filtered list
  bool _isLoading = true;
  final String apiUrl = "http://localhost:3000/stores"; 
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchStores();
  }

  Future<void> _fetchStores() async {
    try {
      final response = await http.get(Uri.parse('$apiUrl'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> list = data['data'];
          if (mounted) setState(() {
             _allStores = list.map((json) => Store.fromJson(json)).toList();
             _filteredStores = _allStores;
             _isLoading = false;
          });
        }
      } else {
         if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterStores(String query) {
     if (query.isEmpty) {
       setState(() => _filteredStores = _allStores);
     } else {
       setState(() {
         // Search by Tags only as requested: "Barra de búsqueda debe buscar por tags"
         _filteredStores = _allStores.where((store) {
            return store.tags.any((tag) => tag.toLowerCase().contains(query.toLowerCase()));
         }).toList();
       });
     }
  }

  @override
  Widget build(BuildContext context) {
    const Color darkRed = Color(0xFF800000); 

    return Scaffold(
      appBar: MyAppBar(
        nombreUsuario: widget.nombreUsuario,
        userId: widget.userId,
        userToken: widget.userToken,
        userImageUrl: widget.userImageUrl,
      ),
      backgroundColor: darkRed, 
      body: Column(
        children: [
          // Filter Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6D5B5), 
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                  child: const Text("Tiendas", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                Expanded(
                  child: Container(
                    height: 35,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: TextField(
                       controller: _searchController,
                       onChanged: _filterStores,
                       decoration: const InputDecoration(
                         border: InputBorder.none,
                         contentPadding: EdgeInsets.only(bottom: 12, left: 10),
                         hintText: "Buscar por tags..."
                       )
                    ),
                  ),
                )
              ],
            ),
          ),
          
          Expanded(
             child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 10),
                  itemCount: _filteredStores.length,
                  itemBuilder: (ctx, i) => _StoreCard(store: _filteredStores[i], 
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InfoTiendaScreen(store: _filteredStores[i], nombreUsuario: widget.nombreUsuario, userId: widget.userId, userToken: widget.userToken, userImageUrl: widget.userImageUrl)))
                  ),
                ),
          )
        ],
      ),
    );
  }
}

class _StoreCard extends StatefulWidget {
  final Store store;
  final VoidCallback onTap;

  const _StoreCard({required this.store, required this.onTap});

  @override
  State<_StoreCard> createState() => _StoreCardState();
}

class _StoreCardState extends State<_StoreCard> {
  bool _isExpanded = false;
  double _averageRating = 0.0;
  bool _loadingRating = true;
  final String baseUrl = "http://localhost:3000";

  @override
  void initState() {
    super.initState();
    _fetchAverageRating();
  }

  Future<void> _fetchAverageRating() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/reviews?id_tienda=${widget.store.id}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> reviews = data['data'] ?? [];
          if (reviews.isEmpty) {
            if (mounted) {
              setState(() {
                _averageRating = widget.store.rating;
                _loadingRating = false;
              });
            }
          } else {
            double total = 0;
            for (var review in reviews) {
              total += (double.tryParse(review['valoracion'].toString()) ?? 5.0);
            }
            if (mounted) {
              setState(() {
                _averageRating = total / reviews.length;
                _loadingRating = false;
              });
            }
          }
        } else {
          if (mounted) {
            setState(() {
              _averageRating = widget.store.rating;
              _loadingRating = false;
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _averageRating = widget.store.rating;
          _loadingRating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color cardBeige = Color(0xFFE6D5B5);

    return Column(
      children: [
        GestureDetector(
          onTap: () {
         
          }, 
          child: Container(
            decoration: BoxDecoration(
              color: cardBeige,
              border: Border.all(color: Colors.black, width: 2),
            ),
            padding: const EdgeInsets.all(20),
            height: 300, 
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black),
                    ),
                    child: Image.network(widget.store.imagePath, fit: BoxFit.cover, errorBuilder: (_,__,___)=>Container(color: const Color.fromARGB(255, 223, 223, 223), child: Center(child: const Icon(Icons.store, color: Color(0xFF800000), size: 70)))),
                  ),
                ),
                const SizedBox(width: 20),
                
                // Info Right
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title and Rating Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title clickable
                          Expanded(
                            child: InkWell(
                              onTap: widget.onTap,
                              child: Text(
                                widget.store.nombre, 
                                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, decoration: TextDecoration.underline)
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Rating
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(border: Border.all(color: Colors.black)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                 Row(children: List.generate(5, (i) => Icon(Icons.star, size: 16, color: i < _averageRating.round() ? Colors.amber : Colors.grey))),
                                 const SizedBox(width: 5),
                                 Text("${_averageRating.toStringAsFixed(1)}/5", style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Tags (1 line max)
                      Text(
                        widget.store.tags.join(", "), 
                        style: TextStyle(color: Colors.grey[700], fontSize: 18, fontStyle: FontStyle.italic),
                        maxLines: 1, overflow: TextOverflow.ellipsis
                      ),
                      const SizedBox(height: 10),
                      // Desc (5 lines)
                      Expanded(
                        child: Text(
                          widget.store.descripcion, 
                          style: const TextStyle(fontSize: 16), 
                          maxLines: 5, overflow: TextOverflow.ellipsis
                        ),
                      ),
                      const SizedBox(height: 5),
                      // Location
                      Text(widget.store.localizacion, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
        
        // Dropdown Header with Arrow on Left
        GestureDetector(
           onTap: () => setState(() => _isExpanded = !_isExpanded),
           child: Container(
             width: double.infinity,
             height: 35,
             margin: EdgeInsets.zero,
             decoration: BoxDecoration(
               color: cardBeige,
               border: Border.all(color: Colors.black, width: 2),
             ),
             child: Row(
               children: [
                 SizedBox(
                   width: 50,
                   child: Center(
                     child: Icon(_isExpanded ? Icons.arrow_upward : Icons.arrow_downward, size: 20),
                   ),
                 ),
                 const Expanded(
                   child: Text(
                     "Tags",
                     style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                   ),
                 ),
               ],
             ),
           ),
        ),
        
        // Dropdown Content ("va a contener todas las tags")
        if (_isExpanded)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
               color: cardBeige,
               border: Border.all(color: Colors.black, width: 2),
               borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(4), bottomRight: Radius.circular(4))
            ),
            child: Text(
              widget.store.tags.join(", "), // ALL tags
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          )
      ],
    );
  }
}
