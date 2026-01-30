import 'package:flutter/material.dart';
import 'package:viniloteca/custom_app_bar.dart';
import 'package:viniloteca/foros.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// Comment Model
class Comment {
  final int id;
  final int userId;
  final String userName;
  final String userToken;
  final String userImage;
  final String date;
  final String text;
  int likes;
  int dislikes;
  final int? parentId;

  Comment({
    required this.id, required this.userId, required this.userName, required this.userToken, required this.userImage,
    required this.date, required this.text, required this.likes, required this.dislikes, this.parentId
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id_comentario'],
      userId: json['id_usuario'],
      userName: json['nombre_usuario'] ?? 'Anon',
      userToken: json['token_usuario'] ?? 'UNKNOWN',
      userImage: json['ruta_foto'] ?? '',
      date: json['fecha_formateada'] ?? '',
      text: json['texto'] ?? '',
      likes: json['likes'] ?? 0,
      dislikes: json['dislikes'] ?? 0,
      parentId: json['id_respuesta_a']
    );
  }
}

class TopicDetailScreen extends StatefulWidget {
  final ForumPost post; 
  final int currentUserId;
  final String? currentUserName;
  final String? currentUserToken;
  final String? currentUserImage;

  const TopicDetailScreen({
    super.key,
    required this.post,
    required this.currentUserId,
    this.currentUserName,
    this.currentUserToken,
    this.currentUserImage,
  });

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  List<Comment> _comments = [];
  bool _isLoading = true;
  final TextEditingController _replyController = TextEditingController();
  int? _replyingToId;
  final String baseUrl = "http://localhost:3000";

  @override
  void initState() {
    super.initState();
    _fetchComments();
  }

  Future<void> _fetchComments() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/comentarios?id_tema=${widget.post.id}&user_id=${widget.currentUserId}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            setState(() {
              _comments = (data['data'] as List).map((json) => Comment.fromJson(json)).toList();
              _isLoading = false;
            });
          }
        }
      }
    } catch (e) {
      _loadMock();
    }
  }

  void _loadMock() {
    if (mounted) {
      setState(() {
        _comments = [
          Comment(id: 1, userId: 101, userName: "UserA", userToken: "TKA", userImage: "", date: "2023-10-10", text: "Gran aporte!", likes: 5, dislikes: 0, parentId: null),
          Comment(id: 2, userId: 102, userName: "UserB", userToken: "TKB", userImage: "", date: "2023-10-10", text: "Totalmente de acuerdo.", likes: 2, dislikes: 0, parentId: 1),
          Comment(id: 3, userId: 103, userName: "UserC", userToken: "TKC", userImage: "", date: "2023-10-11", text: "Yo opino diferente.", likes: 1, dislikes: 4, parentId: null),
        ];
        _isLoading = false;
      });
    }
  }

  Future<void> _postComment() async {
    if (_replyController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Por favor escribe un comentario")));
      return;
    }

    if (widget.currentUserId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Debes estar logeado")));
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/publicar_comentario'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_tema': widget.post.id,
          'id_usuario': widget.currentUserId,
          'texto': _replyController.text.trim(),
          'id_respuesta_a': _replyingToId
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _replyController.clear();
        setState(() => _replyingToId = null);
        _fetchComments();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("¡Comentario añadido!")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error al enviar comentario")));
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color beigeBg = Color(0xFFFDF5E6); 
    const Color cardBeige = Color(0xFFE6D5B5);

    return Scaffold(
      appBar: MyAppBar(
        nombreUsuario: widget.currentUserName,
        userId: widget.currentUserId,
        userToken: widget.currentUserToken,
        userImageUrl: widget.currentUserImage,
      ),
      backgroundColor: beigeBg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 30),
            
            // PART 1: Main Post Card
            Center(
              child: Container(
                width: 900,
                decoration: BoxDecoration(
                  color: cardBeige,
                  border: Border.all(color: Colors.black, width: 2),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left: Album Image Square
                        if (widget.post.imagePath.isNotEmpty)
                          Container(
                             width: 150, height: 150,
                             decoration: BoxDecoration(
                               border: Border.all(color: Colors.black, width: 2),
                             ),
                             child: Image.network(widget.post.imagePath, fit: BoxFit.cover, errorBuilder: (_,__,___)=>Container(color:Colors.grey)),
                          )
                        else
                           Container(width: 150, height: 150, color: Colors.grey),

                        const SizedBox(width: 20),
                        
                        // Right: User Info & Title
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 80, height: 80,
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.black),
                                    ),
                                    child: Image.network(widget.post.creatorImage, fit: BoxFit.cover, errorBuilder: (_,__,___)=>Container(color:Colors.grey)),
                                  ),
                                  const SizedBox(width: 15),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(widget.post.title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                                        Row(
                                          children: [
                                             Text(widget.post.user, style: const TextStyle(fontSize: 18, fontStyle: FontStyle.italic)),
                                             const SizedBox(width: 10),
                                             Text("#${widget.post.creatorToken}", style: const TextStyle(color: Colors.grey)), 
                                          ],
                                        )
                                      ],
                                    ),
                                  ),
                                  Text(widget.post.date, style: const TextStyle(fontSize: 16)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              // Tags (2 lines)
                              Text(
                                widget.post.tags.join(", "), 
                                style: const TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.bold),
                                maxLines: 2, overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Body Text
                    Text(
                      widget.post.body.isNotEmpty ? widget.post.body : "...", 
                      style: const TextStyle(fontSize: 16, height: 1.5)
                    ),
                    const SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         // Responder Button
                         GestureDetector(
                           onTap: () {
                              setState(() => _replyingToId = null);
                           },
                           child: Container(
                             decoration: BoxDecoration(
                               color: const Color(0xFFE6D5B5),
                               border: Border.all(color: Colors.black, width: 2),
                             ),
                             padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                             child: const Text("RESPONDER", style: TextStyle(fontWeight: FontWeight.bold)),
                           ),
                         ),
                         
                         // Likes/Favs
                         Row(
                           children: [
                             IconButton(icon: Icon(widget.post.isFavorite ? Icons.favorite : Icons.favorite_border, color: const Color(0xFF800000), size: 30), onPressed: (){}),
                             const SizedBox(width: 20),
                             InkWell(onTap: (){}, child: Icon(Icons.thumb_up_alt_outlined, size: 30)),
                             Text(widget.post.likes.toString(), style: const TextStyle(fontSize: 18)),
                             const SizedBox(width: 10),
                             InkWell(onTap: (){}, child: Icon(Icons.thumb_down_alt_outlined, size: 30)),
                             Text(widget.post.dislikes.toString(), style: const TextStyle(fontSize: 18)),
                           ],
                         )
                      ],
                    )
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Comment Header
            Container(
              width: 900,
              padding: const EdgeInsets.all(10),
              color: const Color(0xFF800000),
              child: const Text("Comentarios", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            ),
            
            // PART 2: Comments Section
            Container(
               width: 900,
               color: const Color(0xFFE6D5B5),
               padding: const EdgeInsets.all(20),
               child: Column(
                  children: [
                     // Add Comment Box
                     Container(
                       padding: const EdgeInsets.all(10),
                       decoration: BoxDecoration(border: Border.all(color: Colors.black)),
                       child: Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                           if (_replyingToId != null) Text("Respondiendo a comentario #$_replyingToId", style: const TextStyle(color: Colors.grey)),
                           TextField(
                             controller: _replyController,
                             decoration: const InputDecoration(hintText: "Escribe una respuesta..."),
                             maxLines: 3,
                           ),
                           const SizedBox(height: 10),
                           ElevatedButton(
                             onPressed: _postComment, 
                             style: ElevatedButton.styleFrom(
                               backgroundColor: const Color(0xFFE6D5B5),
                               foregroundColor: Colors.black,
                               side: const BorderSide(color: Colors.black, width: 2)
                             ),
                             child: const Text("Enviar", style: TextStyle(fontWeight: FontWeight.bold))
                           )
                         ],
                       ),
                     ),
                     const Divider(color: Colors.black, height: 40, thickness: 2),
                     
                     // List
                     _isLoading 
                       ? const CircularProgressIndicator() 
                       : _comments.isEmpty
                         ? const Text("No hay comentarios aún", style: TextStyle(color: Colors.grey))
                         : ListView.builder(
                       shrinkWrap: true,
                       physics: const NeverScrollableScrollPhysics(),
                       itemCount: _comments.where((c) => c.parentId == null).length,
                       itemBuilder: (ctx, i) {
                          final root = _comments.where((c) => c.parentId == null).toList()[i];
                          return _buildCommentTree(root, 0);
                       },
                     )
                  ],
               ),
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentTree(Comment c, int level) {
     final double indent = level == 0 ? 0 : 40.0;
     final replies = _comments.where((r) => r.parentId == c.id).toList();

     return Column(
       children: [
         Padding(
           padding: EdgeInsets.only(left: indent, bottom: 10),
           child: Container(
              padding: const EdgeInsets.all(10), 
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.black12))
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(border: Border.all(color: Colors.black)),
                      child: Image.network(c.userImage, fit: BoxFit.cover, errorBuilder: (_,__,___)=>const Icon(Icons.person)),
                   ),
                   const SizedBox(width: 10),
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                               Row(
                                 children: [
                                    Text(c.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    const SizedBox(width: 5),
                                    Text("#${c.userToken}", style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                 ],
                               ),
                               Text(c.date, style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(c.text),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                               InkWell(onTap: (){}, child: const Icon(Icons.thumb_up_alt_outlined, size: 16)), 
                               const SizedBox(width: 5), 
                               Text("${c.likes}"),
                               const SizedBox(width: 15),
                               InkWell(onTap: (){}, child: const Icon(Icons.thumb_down_alt_outlined, size: 16)), 
                               const SizedBox(width: 5), 
                               Text("${c.dislikes}"),
                               const Spacer(),
                               TextButton(
                                 onPressed: () {
                                    setState(() => _replyingToId = c.id);
                                 }, 
                                 child: const Text("Responder", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))
                               )
                            ],
                          )
                       ],
                     ),
                   )
                ],
              ),
           ),
         ),
         ...replies.map((r) => _buildCommentTree(r, level + 1)).toList()
       ],
     );
  }
}
