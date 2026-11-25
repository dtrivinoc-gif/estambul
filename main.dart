import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart'
    show OnDeviceTranslator, OnDeviceTranslatorModelManager, TranslateLanguage;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Estambul',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFB71C1C),
      ),
      home: const PantallaPrincipal(),
    );
  }
}

// ---------------------------------------------------------------------------
// Pantalla principal: barra de abajo con las 4 pestañas
// ---------------------------------------------------------------------------

class PantallaPrincipal extends StatefulWidget {
  const PantallaPrincipal({super.key});

  @override
  State<PantallaPrincipal> createState() => _PantallaPrincipalState();
}

class _PantallaPrincipalState extends State<PantallaPrincipal> {
  int _indice = 0;

  static const List<Widget> _paginas = [
    PaginaInicio(),
    PaginaTraductor(),
    PaginaMoneda(),
    PaginaMapa(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _indice, children: _paginas),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.translate),
            label: 'Traductor',
          ),
          NavigationDestination(
            icon: Icon(Icons.currency_exchange),
            label: 'Moneda',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Mapa',
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pestaña 1: Inicio
// ---------------------------------------------------------------------------

class PaginaInicio extends StatelessWidget {
  const PaginaInicio({super.key});

  static const List<List<String>> _frases = [
    ['Hola', 'Merhaba'],
    ['Gracias', 'Teşekkürler'],
    ['Por favor', 'Lütfen'],
    ['Sí / No', 'Evet / Hayır'],
    ['¿Cuánto cuesta?', 'Ne kadar?'],
    ['¿Dónde está el baño?', 'Tuvalet nerede?'],
    ['La cuenta, por favor', 'Hesap lütfen'],
    ['No entiendo', 'Anlamıyorum'],
    ['Ayuda', 'Yardım edin'],
    ['¿Dónde está el hospital?', 'Hastane nerede?'],
  ];

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Estambul', style: tema.textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Tu guía de viaje, sin internet',
          style: tema.textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        Card(
          color: tema.colorScheme.tertiaryContainer,
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Antes de viajar (con internet)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                SizedBox(height: 8),
                Text('1. Traductor: toca "Descargar idiomas".'),
                Text('2. Moneda: toca "Actualizar con internet".'),
                Text('3. Mapa: recorre Estambul con wifi para que quede guardado.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: tema.colorScheme.errorContainer,
          child: const ListTile(
            leading: Icon(Icons.local_hospital),
            title: Text('Emergencias en Turquía: 112'),
            subtitle: Text('Verifica este número antes de viajar'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chile en Turquía',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                SizedBox(height: 8),
                Text(
                  'La embajada está en Ankara, no en Estambul. '
                  'En Estambul hay un consulado honorario.',
                ),
                SizedBox(height: 8),
                Text(
                  'Embajada de Chile (Ankara)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SelectableText(
                  'Reşit Galip Cad. Hafta Sok. No. 4, 06700 Ankara\n'
                  'Tel: +90 312 447 3418\n'
                  'Emergencias: +90 533 314 9609',
                ),
                SizedBox(height: 8),
                Text(
                  'Consulado honorario (Estambul)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SelectableText(
                  'Ahi Evran Cad. No. 6, Aksoy Plaza, Kat 7, Maslak, Sarıyer\n'
                  'Tel: +90 212 259 00 16',
                ),
                SizedBox(height: 8),
                Text(
                  'Datos de la página oficial de la Cancillería. '
                  'Verifícalos antes de viajar.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Frases útiles', style: tema.textTheme.titleLarge),
        const SizedBox(height: 8),
        ..._frases.map(
          (f) => Card(
            child: ListTile(
              title: Text(f[0]),
              subtitle: Text(
                f[1],
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pestaña 2: Traductor español <-> turco (ML Kit, funciona sin internet
// después de descargar los idiomas una vez)
// ---------------------------------------------------------------------------

class PaginaTraductor extends StatefulWidget {
  const PaginaTraductor({super.key});

  @override
  State<PaginaTraductor> createState() => _PaginaTraductorState();
}

class _PaginaTraductorState extends State<PaginaTraductor> {
  final TextEditingController _entrada = TextEditingController();
  final OnDeviceTranslatorModelManager _modelos =
      OnDeviceTranslatorModelManager();
  OnDeviceTranslator? _traductor;

  bool _esATurco = true; // true: español -> turco
  String _resultado = '';
  bool _traduciendo = false;
  bool _descargando = false;
  bool? _modelosListos; // null mientras se revisa

  @override
  void initState() {
    super.initState();
    _crearTraductor();
    _revisarModelos();
  }

  @override
  void dispose() {
    _entrada.dispose();
    _traductor?.close();
    super.dispose();
  }

  void _crearTraductor() {
    _traductor?.close();
    _traductor = OnDeviceTranslator(
      sourceLanguage:
          _esATurco ? TranslateLanguage.spanish : TranslateLanguage.turkish,
      targetLanguage:
          _esATurco ? TranslateLanguage.turkish : TranslateLanguage.spanish,
    );
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  Future<void> _revisarModelos() async {
    try {
      final es =
          await _modelos.isModelDownloaded(TranslateLanguage.spanish.bcpCode);
      final tr =
          await _modelos.isModelDownloaded(TranslateLanguage.turkish.bcpCode);
      if (!mounted) return;
      setState(() => _modelosListos = es && tr);
    } catch (_) {
      if (!mounted) return;
      setState(() => _modelosListos = false);
    }
  }

  Future<void> _descargarIdiomas() async {
    setState(() => _descargando = true);
    try {
      final es = await _modelos.downloadModel(
        TranslateLanguage.spanish.bcpCode,
        isWifiRequired: false,
      );
      final tr = await _modelos.downloadModel(
        TranslateLanguage.turkish.bcpCode,
        isWifiRequired: false,
      );
      if (!mounted) return;
      setState(() => _modelosListos = es && tr);
      _mensaje(
        es && tr
            ? 'Listo. El traductor ya funciona sin internet.'
            : 'No se pudo descargar uno de los idiomas.',
      );
    } catch (e) {
      _mensaje('No se pudo descargar: $e');
    } finally {
      if (mounted) setState(() => _descargando = false);
    }
  }

  Future<void> _traducir() async {
    final texto = _entrada.text.trim();
    if (texto.isEmpty) return;
    setState(() {
      _traduciendo = true;
      _resultado = '';
    });
    try {
      final r = await _traductor!.translateText(texto);
      if (!mounted) return;
      setState(() => _resultado = r);
    } catch (e) {
      _mensaje('No se pudo traducir. ¿Descargaste los idiomas? ($e)');
    } finally {
      if (mounted) setState(() => _traduciendo = false);
    }
  }

  void _invertir() {
    setState(() {
      _esATurco = !_esATurco;
      if (_resultado.isNotEmpty) {
        _entrada.text = _resultado;
      }
      _resultado = '';
      _crearTraductor();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final origen = _esATurco ? 'Español' : 'Turco';
    final destino = _esATurco ? 'Turco' : 'Español';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Traductor', style: tema.textTheme.headlineMedium),
        const SizedBox(height: 16),
        if (_modelosListos == true)
          const Card(
            child: ListTile(
              leading: Icon(Icons.check_circle, color: Colors.green),
              title: Text('Idiomas descargados'),
              subtitle: Text('Funciona sin internet'),
            ),
          )
        else
          Card(
            color: tema.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Primero hay que descargar los idiomas (una sola vez, '
                    'con internet). Cada uno pesa unos 30 MB aproximadamente.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _descargando ? null : _descargarIdiomas,
                    icon: const Icon(Icons.download),
                    label: Text(
                      _descargando ? 'Descargando...' : 'Descargar idiomas',
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(origen, style: tema.textTheme.titleMedium),
            IconButton(
              onPressed: _invertir,
              icon: const Icon(Icons.swap_horiz),
              tooltip: 'Invertir idiomas',
            ),
            Text(destino, style: tema.textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _entrada,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: 'Escribe en $origen',
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _traduciendo ? null : _traducir,
          icon: const Icon(Icons.translate),
          label: Text(_traduciendo ? 'Traduciendo...' : 'Traducir'),
        ),
        const SizedBox(height: 16),
        if (_resultado.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SelectableText(
                      _resultado,
                      style: tema.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _resultado));
                      _mensaje('Copiado');
                    },
                    icon: const Icon(Icons.copy),
                    tooltip: 'Copiar',
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'La traducción automática puede equivocarse. Para temas '
          'importantes (salud, trámites), confirma con una persona.',
          style: tema.textTheme.bodySmall,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pestaña 3: Cambio de moneda
// ---------------------------------------------------------------------------

/// Escribe un número al estilo chileno: 1.234,56
String formatearNumero(double valor, int decimales) {
  final texto = valor.abs().toStringAsFixed(decimales);
  final partes = texto.split('.');
  final entero = partes[0];
  final buffer = StringBuffer();
  for (int i = 0; i < entero.length; i++) {
    final desdeElFinal = entero.length - i;
    buffer.write(entero[i]);
    if (desdeElFinal > 1 && desdeElFinal % 3 == 1) {
      buffer.write('.');
    }
  }
  if (partes.length > 1) {
    buffer.write(',');
    buffer.write(partes[1]);
  }
  return buffer.toString();
}

class PaginaMoneda extends StatefulWidget {
  const PaginaMoneda({super.key});

  @override
  State<PaginaMoneda> createState() => _PaginaMonedaState();
}

class _PaginaMonedaState extends State<PaginaMoneda> {
  static const List<String> _monedas = ['TRY', 'CLP', 'USD'];
  static const Map<String, String> _nombres = {
    'TRY': 'Lira turca',
    'CLP': 'Peso chileno',
    'USD': 'Dólar',
  };

  // Cuántas unidades de cada moneda equivalen a 1 dólar.
  // Son valores aproximados de ejemplo, hasta que actualices.
  final Map<String, double> _tasas = {'USD': 1.0, 'CLP': 950.0, 'TRY': 48.0};
  String _fechaTasas = 'Valores de ejemplo, sin actualizar';
  String _desde = 'TRY';
  final TextEditingController _controlMonto = TextEditingController();
  bool _actualizando = false;

  @override
  void initState() {
    super.initState();
    _cargarGuardado();
  }

  @override
  void dispose() {
    _controlMonto.dispose();
    super.dispose();
  }

  Future<void> _cargarGuardado() async {
    final prefs = await SharedPreferences.getInstance();
    final clp = prefs.getDouble('tasa_CLP');
    final lira = prefs.getDouble('tasa_TRY');
    final fecha = prefs.getString('fecha_tasas');
    if (!mounted) return;
    setState(() {
      if (clp != null) _tasas['CLP'] = clp;
      if (lira != null) _tasas['TRY'] = lira;
      if (fecha != null) _fechaTasas = fecha;
    });
  }

  Future<void> _guardar(String fecha) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('tasa_CLP', _tasas['CLP']!);
    await prefs.setDouble('tasa_TRY', _tasas['TRY']!);
    await prefs.setString('fecha_tasas', fecha);
  }

  String _hoy() {
    final d = DateTime.now();
    return '${d.day}/${d.month}/${d.year}';
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  Future<void> _actualizarConInternet() async {
    setState(() => _actualizando = true);
    try {
      final respuesta = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 15));
      if (respuesta.statusCode != 200) {
        throw Exception('código ${respuesta.statusCode}');
      }
      final datos = jsonDecode(respuesta.body) as Map<String, dynamic>;
      final tasas = datos['rates'] as Map<String, dynamic>;
      final clp = (tasas['CLP'] as num).toDouble();
      final lira = (tasas['TRY'] as num).toDouble();
      final fecha = 'Actualizado el ${_hoy()} con internet';
      if (!mounted) return;
      setState(() {
        _tasas['CLP'] = clp;
        _tasas['TRY'] = lira;
        _fechaTasas = fecha;
      });
      await _guardar(fecha);
      _mensaje('Tasas actualizadas');
    } catch (e) {
      _mensaje('No se pudo actualizar: $e');
    } finally {
      if (mounted) setState(() => _actualizando = false);
    }
  }

  Future<void> _editarAMano() async {
    final controlClp = TextEditingController(text: _tasas['CLP']!.toString());
    final controlLira = TextEditingController(text: _tasas['TRY']!.toString());
    final guardar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tasas a mano'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controlClp,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Pesos chilenos por 1 dólar',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controlLira,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Liras turcas por 1 dólar',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (guardar != true) return;

    final clp = double.tryParse(controlClp.text.replaceAll(',', '.'));
    final lira = double.tryParse(controlLira.text.replaceAll(',', '.'));
    if (clp == null || lira == null || clp <= 0 || lira <= 0) {
      _mensaje('Los números no son válidos');
      return;
    }
    final fecha = 'Puestas a mano el ${_hoy()}';
    if (!mounted) return;
    setState(() {
      _tasas['CLP'] = clp;
      _tasas['TRY'] = lira;
      _fechaTasas = fecha;
    });
    await _guardar(fecha);
  }

  double? _montoIngresado() {
    final monto = double.tryParse(_controlMonto.text.replaceAll(',', '.'));
    if (monto == null || monto < 0) return null;
    return monto;
  }

  String _convertir(String hacia, double monto) {
    final enDolares = monto / _tasas[_desde]!;
    final resultado = enDolares * _tasas[hacia]!;
    return formatearNumero(resultado, hacia == 'CLP' ? 0 : 2);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final monto = _montoIngresado();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Cambio de moneda', style: tema.textTheme.headlineMedium),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controlMonto,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            DropdownButton<String>(
              value: _desde,
              items: _monedas
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _desde = v);
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (monto == null)
          const Text('Escribe un monto para ver el cambio.')
        else
          ..._monedas.where((m) => m != _desde).map(
                (m) => Card(
                  child: ListTile(
                    title: Text(
                      '${_convertir(m, monto)} $m',
                      style: tema.textTheme.titleLarge,
                    ),
                    subtitle: Text(_nombres[m]!),
                  ),
                ),
              ),
        const SizedBox(height: 24),
        Text('Tasas usadas', style: tema.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          '1 USD = ${formatearNumero(_tasas['CLP']!, 2)} CLP\n'
          '1 USD = ${formatearNumero(_tasas['TRY']!, 2)} TRY',
        ),
        const SizedBox(height: 4),
        Text(_fechaTasas, style: tema.textTheme.bodySmall),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _actualizando ? null : _actualizarConInternet,
          icon: const Icon(Icons.refresh),
          label: Text(
            _actualizando ? 'Actualizando...' : 'Actualizar con internet',
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _editarAMano,
          icon: const Icon(Icons.edit),
          label: const Text('Poner tasas a mano'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pestaña 4: Mapa de Estambul
// ---------------------------------------------------------------------------

class Lugar {
  const Lugar(this.nombre, this.categoria, this.punto);

  final String nombre;
  final String categoria;
  final LatLng punto;
}

class PaginaMapa extends StatefulWidget {
  const PaginaMapa({super.key});

  @override
  State<PaginaMapa> createState() => _PaginaMapaState();
}

class _PaginaMapaState extends State<PaginaMapa> {
  static const String _misLugares = 'Mis lugares';

  // Posiciones aproximadas de lugares conocidos.
  static const List<Lugar> _lugares = [
    Lugar('Torre Gálata', 'Turismo', LatLng(41.0256, 28.9744)),
    Lugar('Santa Sofía', 'Turismo', LatLng(41.0086, 28.9802)),
    Lugar('Mezquita Azul', 'Turismo', LatLng(41.0054, 28.9768)),
    Lugar('Palacio Topkapı', 'Turismo', LatLng(41.0115, 28.9834)),
    Lugar('Cisterna Basílica', 'Turismo', LatLng(41.0084, 28.9779)),
    Lugar('Gran Bazar', 'Turismo', LatLng(41.0107, 28.9680)),
    Lugar('Bazar de las Especias', 'Turismo', LatLng(41.0166, 28.9706)),
    Lugar('Mezquita Süleymaniye', 'Turismo', LatLng(41.0162, 28.9640)),
    Lugar('Plaza Taksim', 'Turismo', LatLng(41.0370, 28.9850)),
    Lugar('Palacio Dolmabahçe', 'Turismo', LatLng(41.0392, 29.0000)),
    Lugar('Torre de la Doncella', 'Turismo', LatLng(41.0212, 29.0042)),
    Lugar('Puente de Gálata', 'Turismo', LatLng(41.0200, 28.9737)),
    Lugar('Aeropuerto de Estambul (IST)', 'Transporte', LatLng(41.2753, 28.7519)),
    Lugar('Aeropuerto Sabiha Gökçen (SAW)', 'Transporte', LatLng(40.8986, 29.3092)),
    Lugar('Estación Sirkeci', 'Transporte', LatLng(41.0150, 28.9770)),
    Lugar('Estación Haydarpaşa', 'Transporte', LatLng(41.0021, 29.0194)),
  ];

  final MapController _mapa = MapController();
  final List<Lugar> _mios = [];

  @override
  void initState() {
    super.initState();
    _cargarMios();
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  Future<void> _cargarMios() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString('mis_lugares');
    if (texto == null) return;
    try {
      final lista = jsonDecode(texto) as List<dynamic>;
      final cargados = lista.map((e) {
        final m = e as Map<String, dynamic>;
        return Lugar(
          m['nombre'] as String,
          _misLugares,
          LatLng((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble()),
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _mios
          ..clear()
          ..addAll(cargados);
      });
    } catch (_) {
      // Si el dato guardado está dañado, se ignora.
    }
  }

  Future<void> _guardarMios() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = _mios
        .map((l) => {
              'nombre': l.nombre,
              'lat': l.punto.latitude,
              'lng': l.punto.longitude,
            })
        .toList();
    await prefs.setString('mis_lugares', jsonEncode(lista));
  }

  Future<void> _agregarLugar(LatLng punto) async {
    final control = TextEditingController();
    final nombre = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Guardar este lugar'),
        content: TextField(
          controller: control,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nombre (ej: Hotel, Comisaría)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, control.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (nombre == null || nombre.isEmpty) return;
    if (!mounted) return;
    setState(() => _mios.add(Lugar(nombre, _misLugares, punto)));
    await _guardarMios();
  }

  Future<void> _borrarLugar(Lugar lugar) async {
    setState(() => _mios.remove(lugar));
    await _guardarMios();
  }

  Future<void> _abrirEnGoogleMaps(LatLng p) async {
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${p.latitude},${p.longitude}',
    );
    try {
      final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!ok) _mensaje('No se pudo abrir Google Maps');
    } catch (_) {
      _mensaje('No se pudo abrir Google Maps');
    }
  }

  void _mostrarLugar(Lugar lugar) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lugar.nombre, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(lugar.categoria),
            const SizedBox(height: 4),
            Text(
              '${lugar.punto.latitude.toStringAsFixed(5)}, '
              '${lugar.punto.longitude.toStringAsFixed(5)}',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _abrirEnGoogleMaps(lugar.punto);
              },
              icon: const Icon(Icons.directions),
              label: const Text('Abrir en Google Maps'),
            ),
            if (lugar.categoria == _misLugares)
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _borrarLugar(lugar);
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Borrar este lugar'),
              ),
          ],
        ),
      ),
    );
  }

  Marker _marcador(Lugar lugar) {
    final esMio = lugar.categoria == _misLugares;
    return Marker(
      point: lugar.punto,
      width: 44,
      height: 44,
      child: GestureDetector(
        onTap: () => _mostrarLugar(lugar),
        child: Icon(
          Icons.location_pin,
          size: 44,
          color: esMio ? Colors.blue : Colors.red,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todos = [..._lugares, ..._mios];

    return Column(
      children: [
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            itemCount: todos.length,
            separatorBuilder: (context, i) => const SizedBox(width: 8),
            itemBuilder: (context, i) => ActionChip(
              label: Text(todos[i].nombre),
              onPressed: () => _mapa.move(todos[i].punto, 16),
            ),
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapa,
                options: MapOptions(
                  initialCenter: const LatLng(41.0150, 28.9790),
                  initialZoom: 12.5,
                  minZoom: 8,
                  maxZoom: 18,
                  onLongPress: (posicion, punto) => _agregarLugar(punto),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.estambul.estambul_app',
                  ),
                  MarkerLayer(markers: todos.map(_marcador).toList()),
                ],
              ),
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  color: Colors.white70,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: const Text(
                    '© OpenStreetMap',
                    style: TextStyle(fontSize: 11, color: Colors.black87),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'Mantén presionado el mapa para guardar un lugar (hotel, comisaría, '
            'etc.). Las zonas que veas con internet quedan guardadas para '
            'después. Las posiciones son aproximadas.',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}
