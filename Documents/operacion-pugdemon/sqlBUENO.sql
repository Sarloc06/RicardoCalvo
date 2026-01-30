-- 1. TABLA DE USUARIOS
CREATE TABLE USUARIO (
    id_usuario         INTEGER PRIMARY KEY AUTO_INCREMENT,
    token_usuario      CHAR(8) UNIQUE NOT NULL,
    nombre             VARCHAR(30),
    correo_electronico VARCHAR(255) UNIQUE NOT NULL,
    esModerador        BOOLEAN DEFAULT 0,
    contrasena_cifrada VARCHAR(255) NOT NULL,
    aportaciones       INT DEFAULT 0,
    descripcion        VARCHAR(300),
    fecha_union        DATETIME DEFAULT CURRENT_TIMESTAMP,
    ruta_foto          VARCHAR(255)
);

-- 2. TABLA DE TEMAS (FORO)
CREATE TABLE TEMA (
    id_tema             INTEGER PRIMARY KEY AUTO_INCREMENT,
    id_usuario_creador  INT,
    titulo              VARCHAR(50) NOT NULL,
    cuerpo_texto        TEXT,
    fecha_inicio        DATETIME DEFAULT CURRENT_TIMESTAMP,
    ultima_contribucion DATETIME DEFAULT CURRENT_TIMESTAMP,
    likes               INT DEFAULT 0,
    dislikes            INT DEFAULT 0,
    ruta_foto           VARCHAR(255),
    FOREIGN KEY (id_usuario_creador) REFERENCES USUARIO(id_usuario) ON DELETE CASCADE
);

-- 3. TABLA DE FAVORITOS (TEMAS GUARDADOS)
CREATE TABLE FAVORITOS_TEMA (
    id_usuario  INT,
    id_tema     INT,
    PRIMARY KEY (id_usuario, id_tema),
    FOREIGN KEY (id_usuario) REFERENCES USUARIO(id_usuario) ON DELETE CASCADE,
    FOREIGN KEY (id_tema) REFERENCES TEMA(id_tema) ON DELETE CASCADE
);

-- 4. TABLA DE VOTOS EN TEMAS (LIKES/DISLIKES ÚNICOS)
CREATE TABLE VOTOS_TEMA (
    id_usuario INT,
    id_tema INT,
    tipo_voto TINYINT, -- 1 = Like, -1 = Dislike
    PRIMARY KEY (id_usuario, id_tema),
    FOREIGN KEY (id_usuario) REFERENCES USUARIO(id_usuario) ON DELETE CASCADE,
    FOREIGN KEY (id_tema) REFERENCES TEMA(id_tema) ON DELETE CASCADE
);

-- 5. TABLA DE COMENTARIOS (CON RESPUESTAS ANIDADAS)
CREATE TABLE COMENTARIOS (
    id_comentario   INTEGER PRIMARY KEY AUTO_INCREMENT,
    id_tema         INT NOT NULL,
    id_usuario      INT NOT NULL,
    fecha           DATETIME DEFAULT CURRENT_TIMESTAMP,
    texto           VARCHAR(500),
    likes           INT DEFAULT 0,
    dislikes        INT DEFAULT 0,
    id_respuesta_a  INT NULL, -- <--- NUEVO: Para responder a otro comentario
    FOREIGN KEY (id_tema) REFERENCES TEMA(id_tema) ON DELETE CASCADE,
    FOREIGN KEY (id_usuario) REFERENCES USUARIO(id_usuario) ON DELETE CASCADE,
    FOREIGN KEY (id_respuesta_a) REFERENCES COMENTARIOS(id_comentario) ON DELETE SET NULL
);

-- 6. TABLA DE VOTOS EN COMENTARIOS (NUEVA)
CREATE TABLE VOTOS_COMENTARIO (
    id_usuario INT,
    id_comentario INT,
    tipo_voto TINYINT, -- 1 = Like, -1 = Dislike
    PRIMARY KEY (id_usuario, id_comentario),
    FOREIGN KEY (id_usuario) REFERENCES USUARIO(id_usuario) ON DELETE CASCADE,
    FOREIGN KEY (id_comentario) REFERENCES COMENTARIOS(id_comentario) ON DELETE CASCADE
);

-- 7. TABLA DE TIENDAS
CREATE TABLE TIENDA (
    id_tienda    INTEGER PRIMARY KEY AUTO_INCREMENT,
    nombre       VARCHAR(30) NOT NULL,
    localizacion VARCHAR(100),
    descripcion  VARCHAR(300),
    ruta_foto    VARCHAR(255)
);

-- 8. TABLA DE RESEÑAS DE TIENDAS
CREATE TABLE RESENAS (
    id_tienda   INT,
    id_usuario  INT,
    valoracion  DECIMAL(3,2) NOT NULL,
    texto       VARCHAR(300),
    likes       INT DEFAULT 0,
    dislikes    INT DEFAULT 0,
    PRIMARY KEY (id_tienda, id_usuario), -- Un usuario solo una reseña por tienda
    FOREIGN KEY (id_tienda) REFERENCES TIENDA(id_tienda) ON DELETE CASCADE,
    FOREIGN KEY (id_usuario) REFERENCES USUARIO(id_usuario) ON DELETE CASCADE
);

-- 9. TABLAS DE ETIQUETAS (TAGS)
CREATE TABLE TAG (
    id_tag INTEGER PRIMARY KEY AUTO_INCREMENT,
    nombre VARCHAR(20) UNIQUE NOT NULL
);

CREATE TABLE TAGS_TEMA_UNION (
    id_tag  INT,
    id_tema INT,
    PRIMARY KEY (id_tag, id_tema),
    FOREIGN KEY (id_tag) REFERENCES TAG(id_tag) ON DELETE CASCADE,
    FOREIGN KEY (id_tema) REFERENCES TEMA(id_tema) ON DELETE CASCADE
);

CREATE TABLE TAGS_TIENDA_UNION (
    id_tag     INT,
    id_tienda  INT,
    PRIMARY KEY (id_tag, id_tienda),
    FOREIGN KEY (id_tag) REFERENCES TAG(id_tag) ON DELETE CASCADE,
    FOREIGN KEY (id_tienda) REFERENCES TIENDA(id_tienda) ON DELETE CASCADE
);

-- 10. ENLACES (EXTRA)
CREATE TABLE ENLACES (
    enlace     VARCHAR(50) PRIMARY KEY,
    nombre     VARCHAR(20),
    ruta_icono VARCHAR(255)
);