const db = require('../config/db');
const bcrypt = require('bcrypt');

exports.register = async (req, res) => {
    try {
        const { token, nombre, email, password } = req.body;
        if (!token || !nombre || !email || !password) {
            return res.json({ success: false, message: "Faltan datos" });
        }
        const hash = await bcrypt.hash(password, 10);
        const sql = "INSERT INTO USUARIO (token_usuario, nombre, correo_electronico, contrasena_cifrada) VALUES (?, ?, ?, ?)";
        
        db.query(sql, [token, nombre, email, hash], (err) => {
            if (err) return res.json({ success: false, message: "Correo registrado o error." });
            res.json({ success: true, message: "Registrado" });
        });
    } catch (e) {
        res.json({ success: false, message: e.message });
    }
};

exports.login = (req, res) => {
    const { email, password } = req.body;
    const sql = "SELECT * FROM USUARIO WHERE correo_electronico = ?";
    
    db.query(sql, [email], async (err, results) => {
        if (err || results.length === 0) return res.json({ success: false, message: "Datos incorrectos" });

        const user = results[0];
        const match = await bcrypt.compare(password, user.contrasena_cifrada);

        if (match) {
            // Construir URL completa si tiene foto
            let fotoUrl = null;
            if (user.ruta_foto) {
                fotoUrl = user.ruta_foto.startsWith('http') ? user.ruta_foto : `${req.protocol}://${req.get('host')}${user.ruta_foto}`;
            }

            res.json({
                success: true,
                message: "Login exitoso",
                data: {
                    id_usuario: user.id_usuario,
                    nombre: user.nombre,
                    token: user.token_usuario,
                    foto: fotoUrl
                }
            });
        } else {
            res.json({ success: false, message: "Datos incorrectos" });
        }
    });
};