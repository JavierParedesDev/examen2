import sqlite3
import os
import uuid
from datetime import datetime
from flask import Flask, request, jsonify, send_from_directory
from flask_cors import CORS
from werkzeug.utils import secure_filename
from flask_jwt_extended import JWTManager, create_access_token, jwt_required, get_jwt_identity
from dotenv import load_dotenv

# --- CONFIGURACIÓN ---
load_dotenv() # Cargar variables de entorno
app = Flask(__name__)
CORS(app) # Habilita CORS para permitir peticiones desde Flutter

# Configuración JWT
app.config['JWT_SECRET_KEY'] = os.getenv('SECRET_KEY', 'fallback_secret_key') # Cargar desde .env
jwt = JWTManager(app)

app.config['UPLOAD_FOLDER'] = 'uploads'
app.config['MAX_CONTENT_LENGTH'] = 16 * 1024 * 1024  # Límite de 16MB
ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif'}
DATABASE = 'denuncias.db'
BASE_URL = 'https://uncompressible-unconsolably-nedra.ngrok-free.dev'

# Crear la carpeta de uploads si no existe
if not os.path.exists(app.config['UPLOAD_FOLDER']):
    os.makedirs(app.config['UPLOAD_FOLDER'])

# --- BASE DE DATOS (SQLite) ---

def get_db():
    """Conecta y retorna la base de datos."""
    conn = sqlite3.connect(DATABASE)
    conn.row_factory = sqlite3.Row  # Permite acceder a las columnas como diccionarios
    return conn

def init_db():
    """Inicializa la tabla de denuncias y usuarios."""
    with app.app_context():
        db = get_db()
        cursor = db.cursor()
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS denuncias (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                correo TEXT NOT NULL,
                descripcion TEXT NOT NULL,
                ubicacion_lat REAL NOT NULL,
                ubicacion_lng REAL NOT NULL,
                foto_url TEXT NOT NULL,
                fecha TEXT NOT NULL
            )
        ''')
        
        # Tabla de Usuarios (Simplificada para demo)
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS users (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                email TEXT NOT NULL UNIQUE,
                password TEXT NOT NULL
            )
        ''')
        
        # Crear usuario por defecto si no existe
        cursor.execute('SELECT * FROM users WHERE email = ?', ('admin@duoc.cl',))
        if cursor.fetchone() is None:
            cursor.execute('INSERT INTO users (email, password) VALUES (?, ?)', ('admin@duoc.cl', 'admin123'))
            print("Usuario admin creado: admin@duoc.cl / admin123")
            
        db.commit()

# Inicializar la base de datos al inicio
init_db()

# --- FUNCIONES AUXILIARES ---

def allowed_file(filename):
    """Verifica si la extensión del archivo es permitida."""
    return '.' in filename and \
           filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS

# --- ENDPOINTS REQUERIDOS ---

@app.route('/login', methods=['POST'])
def login():
    """
    POST /login: Autentica al usuario y devuelve un JWT.
    """
    if not request.is_json:
        return jsonify({"msg": "Missing JSON in request"}), 400

    email = request.json.get('email', None)
    password = request.json.get('password', None)

    if not email or not password:
        return jsonify({"msg": "Missing email or password"}), 400

    # Verificar credenciales en DB
    db = get_db()
    cursor = db.cursor()
    cursor.execute('SELECT * FROM users WHERE email = ? AND password = ?', (email, password))
    user = cursor.fetchone()
    db.close()

    if user is None:
        return jsonify({"msg": "Bad username or password"}), 401

    # Crear token
    access_token = create_access_token(identity=email)
    return jsonify(access_token=access_token), 200

@app.route('/api/denuncias', methods=['POST'])
@jwt_required()
def crear_denuncia():
    """
    POST /api/denuncias: Crea una nueva denuncia con subida de imagen (multipart/form-data).
    """
    if 'foto' not in request.files:
        return jsonify({"error": "No se encontró el archivo de la foto"}), 400

    foto_file = request.files['foto']
    
    # Validaciones de datos
    correo = request.form.get('correo')
    descripcion = request.form.get('descripcion')
    ubicacion_lat = request.form.get('ubicacion_lat')
    ubicacion_lng = request.form.get('ubicacion_lng')

    if not all([correo, descripcion, ubicacion_lat, ubicacion_lng]):
        return jsonify({"error": "Faltan campos obligatorios: correo, descripción o ubicación"}), 400
    
    try:
        ubicacion_lat = float(ubicacion_lat)
        ubicacion_lng = float(ubicacion_lng)
    except ValueError:
        return jsonify({"error": "La ubicación debe ser numérica"}), 400

    if foto_file.filename == '':
        return jsonify({"error": "Nombre de archivo de foto no válido"}), 400

    if foto_file and allowed_file(foto_file.filename):
        # Generar nombre único para la imagen
        filename = secure_filename(str(uuid.uuid4()) + '.' + foto_file.filename.rsplit('.', 1)[1].lower())
        filepath = os.path.join(app.config['UPLOAD_FOLDER'], filename)
        foto_file.save(filepath)
        
        # URL accesible de la foto
        foto_url = f"{BASE_URL}/api/uploads/{filename}"
        
        # Guardar en SQLite
        db = get_db()
        cursor = db.cursor()
        fecha_actual = datetime.now().isoformat()
        
        try:
            cursor.execute('''
                INSERT INTO denuncias (correo, descripcion, ubicacion_lat, ubicacion_lng, foto_url, fecha)
                VALUES (?, ?, ?, ?, ?, ?)
            ''', (correo, descripcion, ubicacion_lat, ubicacion_lng, foto_url, fecha_actual))
            db.commit()
            
            nueva_denuncia_id = cursor.lastrowid
            return jsonify({
                "mensaje": "Denuncia creada con éxito",
                "id": nueva_denuncia_id,
                "foto_url": foto_url
            }), 201
            
        except sqlite3.Error as e:
            app.logger.error(f"Error al insertar en DB: {e}")
            return jsonify({"error": "Error interno del servidor al guardar la denuncia"}), 500
        finally:
            db.close()
    
    return jsonify({"error": "Tipo de archivo no permitido"}), 400


@app.route('/api/denuncias', methods=['GET'])
def listar_denuncias():
    """
    GET /api/denuncias: Lista todas las denuncias con miniatura (datos básicos).
    """
    db = get_db()
    cursor = db.cursor()
    
    # Seleccionamos todos los campos para la lista, incluyendo el id y la URL de la foto
    cursor.execute('SELECT id, correo, descripcion, foto_url, fecha, ubicacion_lat, ubicacion_lng FROM denuncias ORDER BY id DESC')
    denuncias = [dict(row) for row in cursor.fetchall()]
    db.close()
    
    return jsonify(denuncias), 200

@app.route('/api/denuncias/<int:id>', methods=['GET'])
def detalle_denuncia(id):
    """
    GET /api/denuncias/<id>: Obtiene el detalle de una denuncia específica.
    """
    db = get_db()
    cursor = db.cursor()
    cursor.execute('SELECT * FROM denuncias WHERE id = ?', (id,))
    denuncia = cursor.fetchone()
    db.close()
    
    if denuncia is None:
        return jsonify({"error": "Denuncia no encontrada"}), 404

    # Convertir el objeto Row a un diccionario para el JSON
    denuncia_dict = dict(denuncia)
    
    return jsonify(denuncia_dict), 200

@app.route('/api/uploads/<filename>')
def serve_file(filename):
    """
    Endpoint para servir archivos estáticos (imágenes) desde la carpeta 'uploads'.
    """
    # Evitar ataques de path traversal con secure_filename (aunque ya está en el POST)
    safe_filename = secure_filename(filename) 
    return send_from_directory(app.config['UPLOAD_FOLDER'], safe_filename)


if __name__ == '__main__':
    print("--- INICIANDO SERVIDOR FLASK ---")
    print(f"La carpeta de subidas es: {os.path.abspath(app.config['UPLOAD_FOLDER'])}")
    print(f"Base de Datos: {os.path.abspath(DATABASE)}")
    print(f"Recuerda cambiar BASE_URL en app.py a la URL de Ngrok (HTTPS) cuando la uses.")
    # Ejecutar en modo debug para desarrollo, pero en producción se recomienda WSGI
    app.run(debug=True, port=5001)