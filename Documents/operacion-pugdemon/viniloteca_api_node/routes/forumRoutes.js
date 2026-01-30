const express = require('express');
const router = express.Router();
const forumController = require('../controllers/forumController');
const upload = require('../middlewares/upload');

// ... (Otras rutas de temas)
router.get('/temas', forumController.getTemas);
router.post('/crear_tema', upload.single('image'), forumController.createTema);
router.post('/votar_tema', forumController.votarTema);
router.post('/toggle_favorito', forumController.toggleFavorito);

// --- AÑADE ESTA LÍNEA ---
router.get('/mis_favoritos', forumController.getMisFavoritos);
// ------------------------

// ... (Rutas de comentarios)
router.get('/comentarios', forumController.getComentarios);
router.post('/publicar_comentario', forumController.postComentario);
router.post('/borrar_comentario', forumController.borrarComentario);
router.post('/votar_comentario', forumController.votarComentario);

module.exports = router;