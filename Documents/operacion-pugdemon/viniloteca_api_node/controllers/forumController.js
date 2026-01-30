const db = require('../config/db');
const path = require('path');
const fs = require('fs');

// Carpeta donde se guardan las fotos de temas
// Ajusta la ruta '../uploads' si tu estructura de carpetas es diferente
const uploadDir = path.join(__dirname, '../uploads');
const topicsDir = path.join(uploadDir, 'topics');

// Asegurar que existe la carpeta topics
if (!fs.existsSync(topicsDir)) {
    if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir);
    fs.mkdirSync(topicsDir);
}

// ==========================================
//                 TEMAS
// ==========================================

exports.getTemas = (req, res) => {
    const userId = req.query.user_id || 0;
    const sql = `
        SELECT 
            T.id_tema, 
            T.titulo, 
            T.cuerpo_texto, 
            T.ruta_foto, 
            T.id_usuario_creador,
            T.likes, 
            T.dislikes,
            DATE_FORMAT(T.fecha_inicio, '%d/%m/%Y') as fecha_formateada,
            U.nombre as nombre_creador,
            U.token_usuario as token_creador,
            U.ruta_foto as foto_creador,
            (SELECT COUNT(*) FROM FAVORITOS_TEMA F WHERE F.id_tema = T.id_tema AND F.id_usuario = ?) as es_favorito,
            (SELECT tipo_voto FROM VOTOS_TEMA V WHERE V.id_tema = T.id_tema AND V.id_usuario = ?) as mi_voto,
            GROUP_CONCAT(TAG.nombre SEPARATOR ',') as tags
        FROM TEMA T
        JOIN USUARIO U ON T.id_usuario_creador = U.id_usuario
        LEFT JOIN TAGS_TEMA_UNION TTU ON T.id_tema = TTU.id_tema
        LEFT JOIN TAG ON TTU.id_tag = TAG.id_tag
        GROUP BY T.id_tema
        ORDER BY T.fecha_inicio DESC
    `;

    db.query(sql, [userId, userId], (err, results) => {
        if (err) return res.json({ success: false, message: err.message });

        // Procesar rutas de imágenes y convertir tags string a array
        const processedResults = results.map(item => ({
            ...item,
            ruta_foto: item.ruta_foto ? (item.ruta_foto.startsWith('http') ? item.ruta_foto : `${req.protocol}://${req.get('host')}${item.ruta_foto}`) : `${req.protocol}://${req.get('host')}/uploads/logo.png`,
            foto_creador: item.foto_creador ? (item.foto_creador.startsWith('http') ? item.foto_creador : `${req.protocol}://${req.get('host')}${item.foto_creador}`) : null,
            tags: item.tags ? item.tags.split(',') : []
        }));

        res.json({ success: true, data: processedResults });
    });
};

exports.createTema = (req, res) => {
    const { titulo, cuerpo, id_usuario, tags } = req.body;
    const file = req.file;

    if (!titulo || !id_usuario) return res.json({ success: false, message: "Faltan datos" });

    const sqlInsert = "INSERT INTO TEMA (titulo, cuerpo_texto, id_usuario_creador, fecha_inicio, likes, dislikes) VALUES (?, ?, ?, NOW(), 0, 0)";

    db.query(sqlInsert, [titulo, cuerpo || "", id_usuario], (err, result) => {
        if (err) return res.json({ success: false, message: err.message });

        const newTopicId = result.insertId;
        let dbPath = null;

        if (file) {
            const ext = path.extname(file.originalname);
            const newName = `${newTopicId}${ext}`;
            const oldPath = file.path;
            const newPath = path.join(topicsDir, newName);

            try {
                if (fs.existsSync(newPath)) fs.unlinkSync(newPath);
                fs.renameSync(oldPath, newPath);
                dbPath = `/uploads/topics/${newName}`;
            } catch (e) {
                console.error(e);
            }
        } else {
            dbPath = "/uploads/logo.png";
        }

        // Actualizar la ruta en la BD
        const sqlUpdate = "UPDATE TEMA SET ruta_foto = ? WHERE id_tema = ?";
        db.query(sqlUpdate, [dbPath, newTopicId], (err) => {
            if (err) return res.json({ success: false, message: err.message });

            // Procesar tags si existen
            if (tags && tags.trim().length > 0) {
                const tagArray = tags.split(',').map(tag => tag.trim()).filter(tag => tag.length > 0);
                
                // Insertar o encontrar cada tag
                let processed = 0;
                tagArray.forEach(tagName => {
                    const sqlTag = "INSERT INTO TAG (nombre) VALUES (?) ON DUPLICATE KEY UPDATE id_tag=LAST_INSERT_ID(id_tag)";
                    db.query(sqlTag, [tagName], (err, tagResult) => {
                        if (!err) {
                            const tagId = tagResult.insertId;
                            const sqlTagRelation = "INSERT INTO TAGS_TEMA_UNION (id_tag, id_tema) VALUES (?, ?)";
                            db.query(sqlTagRelation, [tagId, newTopicId]);
                        }
                        processed++;
                        if (processed === tagArray.length) {
                            res.json({ success: true, message: "Tema creado correctamente" });
                        }
                    });
                });
            } else {
                res.json({ success: true, message: "Tema creado correctamente" });
            }
        });
    });
};

exports.votarTema = (req, res) => {
    const { id_usuario, id_tema, tipo } = req.body;
    if (!id_usuario || !id_tema || !tipo) return res.json({ success: false, message: "Datos incompletos" });

    const checkSql = "SELECT tipo_voto FROM VOTOS_TEMA WHERE id_usuario = ? AND id_tema = ?";
    db.query(checkSql, [id_usuario, id_tema], (err, results) => {
        if (err) return res.json({ success: false, message: err.message });

        if (results.length > 0) {
            const votoAnterior = results[0].tipo_voto;
            if (votoAnterior == tipo) {
                // Quitar voto
                db.query("DELETE FROM VOTOS_TEMA WHERE id_usuario = ? AND id_tema = ?", [id_usuario, id_tema]);
                const update = (tipo == 1) ? "UPDATE TEMA SET likes = likes - 1 WHERE id_tema = ?" : "UPDATE TEMA SET dislikes = dislikes - 1 WHERE id_tema = ?";
                db.query(update, [id_tema]);
                res.json({ success: true, action: "removed" });
            } else {
                // Cambiar voto
                db.query("UPDATE VOTOS_TEMA SET tipo_voto = ? WHERE id_usuario = ? AND id_tema = ?", [tipo, id_usuario, id_tema]);
                const update = (tipo == 1)
                    ? "UPDATE TEMA SET likes = likes + 1, dislikes = dislikes - 1 WHERE id_tema = ?"
                    : "UPDATE TEMA SET dislikes = dislikes + 1, likes = likes - 1 WHERE id_tema = ?";
                db.query(update, [id_tema]);
                res.json({ success: true, action: "changed" });
            }
        } else {
            // Nuevo voto
            db.query("INSERT INTO VOTOS_TEMA (id_usuario, id_tema, tipo_voto) VALUES (?, ?, ?)", [id_usuario, id_tema, tipo]);
            const update = (tipo == 1) ? "UPDATE TEMA SET likes = likes + 1 WHERE id_tema = ?" : "UPDATE TEMA SET dislikes = dislikes + 1 WHERE id_tema = ?";
            db.query(update, [id_tema]);
            res.json({ success: true, action: "added" });
        }
    });
};

exports.toggleFavorito = (req, res) => {
    const { id_usuario, id_tema } = req.body;
    const checkSql = "SELECT COUNT(*) AS count FROM FAVORITOS_TEMA WHERE id_usuario = ? AND id_tema = ?";

    db.query(checkSql, [id_usuario, id_tema], (err, results) => {
        if (err) return res.json({ success: false, message: err.message });

        if (results[0].count > 0) {
            db.query("DELETE FROM FAVORITOS_TEMA WHERE id_usuario = ? AND id_tema = ?", [id_usuario, id_tema]);
            res.json({ success: true, isFav: false });
        } else {
            db.query("INSERT INTO FAVORITOS_TEMA (id_usuario, id_tema) VALUES (?, ?)", [id_usuario, id_tema]);
            res.json({ success: true, isFav: true });
        }
    });
};

// 14. OBTENER MIS FAVORITOS (Para la pantalla de Favoritos)
exports.getMisFavoritos = (req, res) => {
    const userId = req.query.user_id;
    if (!userId) return res.json({ success: false, message: "Falta ID usuario" });

    const sql = `
        SELECT 
            T.id_tema, T.titulo, T.cuerpo_texto, T.ruta_foto, 
            T.id_usuario_creador, -- <--- También aquí para poder ir al perfil desde favoritos
            T.likes, T.dislikes,
            DATE_FORMAT(T.fecha_inicio, '%d/%m/%Y') as fecha_formateada,
            U.nombre as nombre_creador,
            U.token_usuario as token_creador,
            U.ruta_foto as foto_creador,
            1 as es_favorito, 
            (SELECT tipo_voto FROM VOTOS_TEMA V WHERE V.id_tema = T.id_tema AND V.id_usuario = ?) as mi_voto
        FROM FAVORITOS_TEMA F
        JOIN TEMA T ON F.id_tema = T.id_tema
        JOIN USUARIO U ON T.id_usuario_creador = U.id_usuario
        WHERE F.id_usuario = ?
        ORDER BY F.id_tema DESC
    `;

    db.query(sql, [userId, userId], (err, results) => {
        if (err) return res.json({ success: false, message: err.message });

        const processedResults = results.map(item => ({
            ...item,
            ruta_foto: item.ruta_foto ? (item.ruta_foto.startsWith('http') ? item.ruta_foto : `${req.protocol}://${req.get('host')}${item.ruta_foto}`) : `${req.protocol}://${req.get('host')}/uploads/logo.png`,
            foto_creador: item.foto_creador ? (item.foto_creador.startsWith('http') ? item.foto_creador : `${req.protocol}://${req.get('host')}${item.foto_creador}`) : null
        }));

        res.json({ success: true, data: processedResults });
    });
};

// ==========================================
//              COMENTARIOS
// ==========================================

exports.getComentarios = (req, res) => {
    const { id_tema, user_id } = req.query;
    const currentUserId = user_id || 0;

    const sql = `
        SELECT 
            C.id_comentario, C.texto, C.id_usuario,
            DATE_FORMAT(C.fecha, '%d/%m/%Y %H:%i') as fecha_formateada,
            U.nombre, U.ruta_foto, U.token_usuario,
            C.id_respuesta_a, 
            COALESCE(C.likes, 0) as likes,
            COALESCE(C.dislikes, 0) as dislikes,
            (SELECT tipo_voto FROM VOTOS_COMENTARIO V WHERE V.id_comentario = C.id_comentario AND V.id_usuario = ?) as mi_voto
        FROM COMENTARIOS C
        JOIN USUARIO U ON C.id_usuario = U.id_usuario
        WHERE C.id_tema = ?
        ORDER BY C.fecha ASC
    `;

    db.query(sql, [currentUserId, id_tema], (err, results) => {
        if (err) return res.json({ success: false, message: err.message });

        const processedResults = results.map(item => ({
            ...item,
            ruta_foto: item.ruta_foto ? (item.ruta_foto.startsWith('http') ? item.ruta_foto : `${req.protocol}://${req.get('host')}${item.ruta_foto}`) : null,
            mi_voto: item.mi_voto || 0
        }));
        res.json({ success: true, data: processedResults });
    });
};

exports.postComentario = (req, res) => {
    const { id_tema, id_usuario, texto, id_respuesta_a } = req.body;
    if (!texto) return res.json({ success: false, message: "Texto vacío" });

    const sql = "INSERT INTO COMENTARIOS (id_tema, id_usuario, texto, fecha, likes, dislikes, id_respuesta_a) VALUES (?, ?, ?, NOW(), 0, 0, ?)";
    db.query(sql, [id_tema, id_usuario, texto, id_respuesta_a || null], (err) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, message: "Comentario publicado" });
    });
};

exports.borrarComentario = (req, res) => {
    const { id_comentario, id_usuario } = req.body;
    // Solo borra si coincide ID usuario
    const sql = "DELETE FROM COMENTARIOS WHERE id_comentario = ? AND id_usuario = ?";

    db.query(sql, [id_comentario, id_usuario], (err, result) => {
        if (err) return res.json({ success: false, message: err.message });
        if (result.affectedRows === 0) return res.json({ success: false, message: "No autorizado o no encontrado" });
        res.json({ success: true, message: "Borrado" });
    });
};

exports.votarComentario = (req, res) => {
    const { id_usuario, id_comentario, tipo } = req.body;
    if (!id_usuario || !id_comentario || !tipo) return res.json({ success: false, message: "Faltan datos" });

    const checkSql = "SELECT tipo_voto FROM VOTOS_COMENTARIO WHERE id_usuario = ? AND id_comentario = ?";
    db.query(checkSql, [id_usuario, id_comentario], (err, results) => {
        if (err) return res.json({ success: false, message: err.message });

        if (results.length > 0) {
            const votoAnterior = results[0].tipo_voto;
            if (votoAnterior == tipo) {
                // Quitar
                db.query("DELETE FROM VOTOS_COMENTARIO WHERE id_usuario = ? AND id_comentario = ?", [id_usuario, id_comentario]);
                const update = (tipo == 1) ? "UPDATE COMENTARIOS SET likes = likes - 1 WHERE id_comentario = ?" : "UPDATE COMENTARIOS SET dislikes = dislikes - 1 WHERE id_comentario = ?";
                db.query(update, [id_comentario]);
                res.json({ success: true });
            } else {
                // Cambiar
                db.query("UPDATE VOTOS_COMENTARIO SET tipo_voto = ? WHERE id_usuario = ? AND id_comentario = ?", [tipo, id_usuario, id_comentario]);
                const update = (tipo == 1)
                    ? "UPDATE COMENTARIOS SET likes = likes + 1, dislikes = dislikes - 1 WHERE id_comentario = ?"
                    : "UPDATE COMENTARIOS SET dislikes = dislikes + 1, likes = likes - 1 WHERE id_comentario = ?";
                db.query(update, [id_comentario]);
                res.json({ success: true });
            }
        } else {
            // Nuevo
            db.query("INSERT INTO VOTOS_COMENTARIO (id_usuario, id_comentario, tipo_voto) VALUES (?, ?, ?)", [id_usuario, id_comentario, tipo]);
            const update = (tipo == 1) ? "UPDATE COMENTARIOS SET likes = likes + 1 WHERE id_comentario = ?" : "UPDATE COMENTARIOS SET dislikes = dislikes + 1 WHERE id_comentario = ?";
            db.query(update, [id_comentario]);
            res.json({ success: true });
        }
    });
};