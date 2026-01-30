import 'package:flutter/material.dart';
import 'package:viniloteca/home_screen.dart';
import 'package:viniloteca/tiendas.dart';
import 'package:viniloteca/foros.dart';
import 'package:viniloteca/favoritos_screen.dart';
import 'package:viniloteca/login_screen.dart';
import 'package:viniloteca/profile_screen.dart';

class MyAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? nombreUsuario;
  final int? userId;
  final String? userToken;
  final String? userImageUrl;

  const MyAppBar({
    super.key,
    this.nombreUsuario,
    this.userId,
    this.userToken,
    this.userImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    // Beige background similar to design
    final Color beige = const Color(0xFFE6D5B5);

    return Container(
      decoration: BoxDecoration(
        color: beige,
        border: const Border(bottom: BorderSide(color: Colors.black, width: 2)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 0), // Full width
          child: Row(
            children: [
              const SizedBox(width: 20),
              // Logo Section
              InkWell(
                onTap: () {
                   Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HomeScreen(
                          nombreUsuario: nombreUsuario,
                          userId: userId,
                          userToken: userToken,
                          userImageUrl: userImageUrl,
                        )
                      )
                    );
                },
                child: Image.asset(
                  'assets/logo.png',
                  height: 60,
                  width: 60,
                  fit: BoxFit.contain,
                ),
              ),
              
              const SizedBox(width: 30),

              // Search Bar - White Pill
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: Colors.transparent), 
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Row(
                    children: const [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.only(bottom: 12),
                          ),
                        ),
                      ),
                      Icon(Icons.search, color: Colors.black),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 30),

              // Menu Items: Foro | Tiendas | Favoritos
              _NavText(
                text: "Foro", 
                onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ForumListPage(nombreUsuario: nombreUsuario, userId: userId, userToken: userToken, userImageUrl: userImageUrl)))
              ),
              _VerticalDivider(),
              _NavText(
                text: "Tiendas", 
                onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TiendasScreen(nombreUsuario: nombreUsuario, userId: userId, userToken: userToken, userImageUrl: userImageUrl)))
              ),
              _VerticalDivider(),
              _NavText(
                text: "Favoritos", 
                onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FavoritosScreen(nombreUsuario: nombreUsuario, userId: userId, userToken: userToken, userImageUrl: userImageUrl)))
              ),

              const SizedBox(width: 20),

              // User Logic Section
              if (userId != null) 
                 Row(
                   children: [
                     Column(
                       mainAxisAlignment: MainAxisAlignment.center,
                       crossAxisAlignment: CrossAxisAlignment.end,
                       children: [
                         Text(nombreUsuario ?? "Usuario", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                         Text("#${userId ?? "ID"}", style: const TextStyle(fontSize: 11, color: Colors.black87, fontWeight: FontWeight.w500)),
                         InkWell(
                           onTap: () {
                             // Log out logic could go here
                             Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                           },
                           child: const Text("Log out", style: TextStyle(fontSize: 10, height: 1.2)),
                         )
                       ],
                     ),
                     const SizedBox(width: 10),
                     InkWell(
                       onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(currentUserId: userId!, currentUserToken: userToken ?? '', currentUserImage: userImageUrl, currentUserName: nombreUsuario))),
                       child: Container(
                         height: 70, // Matches AppBar height
                         width: 70,
                         color: const Color(0xFFCC3333), // Red box
                         child: Center(
                           child: userImageUrl != null && userImageUrl!.isNotEmpty
                              ? Image.network(userImageUrl!, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Icon(Icons.person_outline, size: 40, color: Colors.black))
                              : const Icon(Icons.person_outline, size: 40, color: Colors.black), // As seen in image, outline black/dark
                         ),
                       ),
                     )
                   ],
                 )
              else
                 Row(
                   children: [
                     Column(
                       mainAxisAlignment: MainAxisAlignment.center,
                       crossAxisAlignment: CrossAxisAlignment.end,
                       children: [
                         const Text("Invitado", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                         InkWell(
                           onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                           child: const Text("Log in", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                         )
                       ],
                     ),
                     const SizedBox(width: 10),
                     Container(
                       height: 70,
                       width: 70,
                       color: const Color(0xFFCC3333),
                       child: const Icon(Icons.person_outline, size: 40, color: Colors.black),
                     )
                   ],
                 )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(70);
}

class _NavText extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _NavText({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15.0),
        child: Text(
          text,
          style: const TextStyle(fontSize: 20, color: Colors.black, fontFamily: 'RobotoCondensed'), // Narrow looking font
        ),
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 2,
      height: 40,
      color: Colors.black,
    );
  }
}
