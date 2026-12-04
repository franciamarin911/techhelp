/// Una categoría de solicitudes (tabla "categorias").
class Categoria {
  final String clave;
  final String nombre;
  final bool activa;

  const Categoria({
    required this.clave,
    required this.nombre,
    required this.activa,
  });

  factory Categoria.desdeMapa(Map<String, dynamic> mapa) {
    return Categoria(
      clave: mapa['clave'] as String,
      nombre: mapa['nombre'] as String,
      activa: mapa['activa'] as bool,
    );
  }
}