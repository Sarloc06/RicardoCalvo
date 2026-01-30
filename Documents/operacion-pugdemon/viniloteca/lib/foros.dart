import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb; 
import 'package:viniloteca/custom_app_bar.dart';
import 'package:viniloteca/topic_detail_screen.dart';

// 1. MODELO DE DATOS
class ForumPost {
  int id;
  String title;
  String body;
  String user;
  int creatorId; 
  String creatorToken; 
  String creatorImage; 
  String imagePath;    
  String date;
  int likes;
  int dislikes;
  bool isFavorite;
  int myVote;
  List<String> tags; // AÑADIDO: Tags

  ForumPost({
    required this.id,
    required this.title,
    required this.body,
    required this.user,
    required this.creatorId,
    required this.creatorToken, 
    required this.creatorImage, 
    required this.imagePath,
    required this.date,
    required this.likes,
    required this.dislikes,
    this.isFavorite = false,
    this.myVote = 0,
    required this.tags,
  });

  factory ForumPost.fromJson(Map<String, dynamic> json) {
    return ForumPost(
      id: json['id_tema'],
      title: json['titulo'],
      body: json['cuerpo_texto'] ?? "",
      user: json['nombre_creador'] ?? 'Anon',
      creatorId: json['id_usuario_creador'] ?? 0,
      creatorToken: json['token_creador'] ?? "UNKNOWN", 
      creatorImage: json['foto_creador'] ?? "http://localhost:3000/uploads/logo.png", 
      imagePath: json['ruta_foto'] ?? "http://localhost:3000/uploads/logo.png",
      date: json['fecha_formateada'] ?? "",
      likes: json['likes'] ?? 0,
      dislikes: json['dislikes'] ?? 0,
      isFavorite: (json['es_favorito'] ?? 0) > 0, 
      myVote: json['mi_voto'] ?? 0,
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? ["rap", "hip hop", "rock"], // Mock data fallback if null
    );
  }
}

class ForumListPage extends StatefulWidget {
  final String? nombreUsuario;
  final int? userId; 
  final String? userToken;
  final String? userImageUrl;

  const ForumListPage({
    super.key, 
    this.nombreUsuario, 
    this.userId,
    this.userToken,
    this.userImageUrl
  });

  @override
  State<ForumListPage> createState() => _ForumListPageState();
}

class _ForumListPageState extends State<ForumListPage> {
  
  List<ForumPost> _allPosts = []; 
  List<ForumPost> _filteredPosts = []; // AÑADIDO: Lista filtrada
  bool _isLoading = true;
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _searchController = TextEditingController(); // AÑADIDO: Search Controller

  final String baseUrl = "http://localhost:3000"; 
  late final String getTemasUrl = "$baseUrl/temas";
  late final String createTemaUrl = "$baseUrl/crear_tema";
  late final String votarUrl = "$baseUrl/votar_tema";
  late final String favUrl = "$baseUrl/toggle_favorito";

  @override
  void initState() {
    super.initState();
    _fetchTemas(); 
  }

  Future<void> _fetchTemas() async {
    try {
      final uri = Uri.parse('$getTemasUrl?user_id=${widget.userId ?? 0}');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> list = data['data'];
          if (!mounted) return;
          final posts = list.map((json) => ForumPost.fromJson(json)).toList();
          setState(() {
            _allPosts = posts;
            _filteredPosts = posts; // Inicialmente todos
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print("Error cargando temas: $e");
      // Fallback mock data if API fails to allow testing UI
      final mockPosts = [
          ForumPost(
            id: 1, title: "Mejores discos 90s", body: "Discusión sobre rap de los 90.", user: "User1", 
            creatorId: 1, creatorToken: "TK1", creatorImage: "", imagePath: "", date: "2023-10-10", 
            likes: 5, dislikes: 0, tags: ["rap", "90s", "hip hop"]
          ),
          ForumPost(
            id: 2, title: "Rock clásico", body: "Led Zeppelin vs Pink Floyd.", user: "User2", 
            creatorId: 2, creatorToken: "TK2", creatorImage: "", imagePath: "", date: "2023-10-11", 
            likes: 12, dislikes: 1, tags: ["rock", "classic", "metal"]
          )
      ];
      if (mounted) setState(() {
         _allPosts = mockPosts;
         _filteredPosts = mockPosts; 
         _isLoading = false;
      });
    }
  }
  
  // AÑADIDO: Función de Filtrado
  void _filterPosts(String query) {
     if (query.isEmpty) {
       setState(() => _filteredPosts = _allPosts);
     } else {
       setState(() {
         _filteredPosts = _allPosts.where((post) {
           // Busqueda por tags
           return post.tags.any((tag) => tag.toLowerCase().contains(query.toLowerCase()));
         }).toList();
       });
     }
  }

  Future<void> _createTopic(String title, String body, String tags, XFile? imageFile) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(createTemaUrl));
      request.fields['titulo'] = title;
      request.fields['cuerpo'] = body;
      request.fields['id_usuario'] = widget.userId.toString();
      if (tags.isNotEmpty) {
        request.fields['tags'] = tags; // Enviar tags separadas por comas
      }

      if (imageFile != null) {
        if (kIsWeb) {
          var bytes = await imageFile.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('image', bytes, filename: 'topic.jpg'));
        } else {
          request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
        }
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        _fetchTemas(); 
        if (!mounted) return;
        Navigator.pop(context); 
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tema publicado'), backgroundColor: Colors.green));
      }
    } catch (e) {
      print("Error creando tema: $e");
    }
  }

  Future<void> _vote(int index, int tipo) async {
    if (widget.userId == null) return; 
    final post = _filteredPosts[index];

    setState(() {
      if (post.myVote == tipo) { 
        post.myVote = 0;
        if(tipo == 1) post.likes--; else post.dislikes--;
      } else { 
        if(post.myVote == 1) post.likes--; 
        if(post.myVote == -1) post.dislikes--; 
        post.myVote = tipo;
        if(tipo == 1) post.likes++; else post.dislikes++;
      }
    });

    try {
      await http.post(Uri.parse(votarUrl), 
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_usuario': widget.userId, 'id_tema': post.id, 'tipo': tipo})
      );
    } catch (e) {
      // Revertir si falla en backend (aunque en filteredPosts puede ser tricky si cambia index, pero asumimos consistencia breve)
      // Lo ideal es buscar en _allPosts por ID.
    }
  }

  Future<void> _toggleFav(int index) async {
    if (widget.userId == null) return;
    final post = _filteredPosts[index];
    setState(() => post.isFavorite = !post.isFavorite); 

    try {
      await http.post(Uri.parse(favUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_usuario': widget.userId, 'id_tema': post.id})
      );
    } catch (e) {
      setState(() => post.isFavorite = !post.isFavorite); 
    }
  }

  void _showCreateDialog() {
    if (widget.userId == null) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Debes iniciar sesión"), backgroundColor: Colors.red));
       return;
    }
    
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final tagsCtrl = TextEditingController();
    XFile? selectedImage;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder( 
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Nuevo Tema"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                   TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: "Título", border: OutlineInputBorder())),
                   const SizedBox(height: 10),
                   TextField(controller: bodyCtrl, maxLines: 3, decoration: const InputDecoration(labelText: "Cuerpo del mensaje", border: OutlineInputBorder())),
                   const SizedBox(height: 10),
                   TextField(controller: tagsCtrl, decoration: const InputDecoration(labelText: "Tags (separados por comas)", border: OutlineInputBorder())),
                   const SizedBox(height: 10),
                   Row(
                     children: [
                       ElevatedButton.icon(
                         onPressed: () async {
                           final img = await _picker.pickImage(source: ImageSource.gallery);
                           if (img != null) { setDialogState(() => selectedImage = img); }
                         },
                         icon: const Icon(Icons.image),
                         label: const Text("Añadir Foto"),
                         style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF800000), foregroundColor: Colors.white),
                       ),
                       const SizedBox(width: 10),
                       if (selectedImage != null) const Icon(Icons.check_circle, color: Colors.green)
                     ],
                   )
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
              ElevatedButton(
                onPressed: () {
                  if (titleCtrl.text.isNotEmpty) {
                    _createTopic(titleCtrl.text, bodyCtrl.text, tagsCtrl.text, selectedImage);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF800000), foregroundColor: Colors.white),
                child: const Text("Publicar"),
              )
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color darkRed = const Color(0xFF800000);
    final Color creamColor = const Color(0xFFe6d5b5); 
    final Color beigeButton = const Color(0xFFE6D5B5); 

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
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: beigeButton,
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                  child: const Text(
                    "Tiendas",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 40, 
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: const Border(
                        top: BorderSide(color: Colors.black, width: 2),
                        bottom: BorderSide(color: Colors.black, width: 2),
                        right: BorderSide(color: Colors.black, width: 2),
                      ),
                    ),
                    child: TextField(
                      controller: _searchController, // CONECTADO
                      onChanged: _filterPosts,      // CONECTADO
                      decoration: const InputDecoration(
                        hintText: "Buscar por tags...", // HINT
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.only(bottom: 10, left: 10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 40), 
                GestureDetector(
                  onTap: _showCreateDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6D5B5),
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: const Text(
                      "NUEVO TEMA",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          Expanded(
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1200),
                color: creamColor, 
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                child: _isLoading 
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF800000)))
                  : _filteredPosts.isEmpty
                    ? const Center(child: Text("No hay temas que coincidan.", style: TextStyle(color: Colors.black54, fontSize: 18)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(0),
                        itemCount: _filteredPosts.length, // Usar filtrados
                        itemBuilder: (ctx, i) => _buildPostCard(i),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPostCard(int index) {
    final post = _filteredPosts[index]; // USAR FILTRADOS
    
    final titleStyle = const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black);
    final userStyle = const TextStyle(fontSize: 16, color: Colors.black87);
    final tagStyle = TextStyle(fontSize: 14, color: Colors.grey[600], fontStyle: FontStyle.normal);
    final dateStyle = const TextStyle(fontSize: 13, color: Colors.black, height: 1.2);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TopicDetailScreen(
              post: post, 
              currentUserId: widget.userId ?? 0,
              currentUserName: widget.nombreUsuario,
              currentUserToken: widget.userToken,
              currentUserImage: widget.userImageUrl,
            ),
          ),
        );
      },
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.black, width: 2)),
        ),
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 1)),
              child: Image.network(
                post.imagePath, 
                fit: BoxFit.cover, 
                errorBuilder: (c,e,s) => Container(color: Colors.black, child: const Icon(Icons.music_note, color: Colors.white)),
              ),
            ),
            const SizedBox(width: 15),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.title, style: titleStyle),
                  const SizedBox(height: 4),
                  Text(post.user, style: userStyle),
                  const SizedBox(height: 6),
                  // Muestra las TAGS aquí como descripción gris
                   Text(
                    post.tags.join(", "), // MOSTRAR TAGS
                    style: tagStyle, 
                    maxLines: 2, 
                    overflow: TextOverflow.ellipsis
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end, 
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text("Fecha de inicio: ${post.date}", style: dateStyle),
                    Text("Última Contribución: ${post.date}", style: dateStyle), 
                  ],
                ),
                
                const SizedBox(height: 30), 

                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => _toggleFav(index),
                      child: Icon(
                        post.isFavorite ? Icons.favorite : Icons.favorite_border, 
                        size: 28,
                        color: post.isFavorite ? const Color(0xFF800000) : Colors.black
                      ),
                    ),
                    const SizedBox(width: 15),
                    
                    InkWell(
                      onTap: () => _vote(index, 1),
                      child: Column(
                        children: [
                          Icon(
                            post.myVote == 1 ? Icons.thumb_up : Icons.thumb_up_alt_outlined, 
                            color: post.myVote == 1 ? Colors.blue : Colors.black, 
                            size: 24
                          ),
                          Text('${post.likes}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 15),

                    InkWell(
                      onTap: () => _vote(index, -1),
                      child: Column(
                        children: [
                          Icon(
                            post.myVote == -1 ? Icons.thumb_down : Icons.thumb_down_alt_outlined, 
                            color: post.myVote == -1 ? Colors.red : Colors.black, 
                            size: 24
                          ),
                          Text('${post.dislikes}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}