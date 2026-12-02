import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Proyecto Babel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF37474F),
      ),
      home: const PantallaPrincipal(),
    );
  }
}

// ---------------------------------------------------------------------------
// Voz: leer textos en voz alta (la voz del teléfono)
// ---------------------------------------------------------------------------

class Voz {
  static final FlutterTts _tts = FlutterTts();

  /// Devuelve null si habló bien, o un texto explicando el problema.
  static Future<String?> hablar(String texto, String idioma) async {
    try {
      final disponible = await _tts.isLanguageAvailable(idioma);
      if (disponible != true && disponible != 1) {
        return 'Tu teléfono no tiene la voz de este idioma. Instálala en los '
            'ajustes de "Texto a voz" de Google.';
      }
      await _tts.setLanguage(idioma);
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1.0);
      await _tts.stop();
      await _tts.speak(texto);
      return null;
    } catch (e) {
      return 'No se pudo reproducir el audio: $e';
    }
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

class Categoria {
  const Categoria(this.titulo, this.icono, this.frases);

  final String titulo;
  final IconData icono;
  final List<List<String>> frases; // cada una: [español, turco]
}

class PaginaInicio extends StatelessWidget {
  const PaginaInicio({super.key});

  static const List<Categoria> _categorias = [
    Categoria('Lo básico', Icons.waving_hand, [
      ['Hola', 'Merhaba'],
      ['Buenos días', 'Günaydın'],
      ['Buenas tardes', 'İyi günler'],
      ['Buenas noches (saludo)', 'İyi akşamlar'],
      ['Buenas noches (para dormir)', 'İyi geceler'],
      ['Adiós', 'Hoşça kalın'],
      ['Gracias', 'Teşekkürler'],
      ['Muchas gracias', 'Çok teşekkür ederim'],
      ['De nada', 'Rica ederim'],
      ['Por favor', 'Lütfen'],
      ['Sí / No', 'Evet / Hayır'],
      ['Perdón / Disculpe', 'Affedersiniz'],
      ['Lo siento', 'Özür dilerim'],
      ['Mucho gusto', 'Memnun oldum'],
      ['Soy chileno/a', 'Şililiyim'],
      ['¿Habla español?', 'İspanyolca biliyor musunuz?'],
      ['¿Habla inglés?', 'İngilizce biliyor musunuz?'],
      ['No hablo turco', 'Türkçe bilmiyorum'],
      ['No entiendo', 'Anlamıyorum'],
      ['Sí, entiendo', 'Anlıyorum'],
      ['¿Puede repetir?', 'Tekrar edebilir misiniz?'],
      ['Más despacio, por favor', 'Daha yavaş konuşur musunuz?'],
      ['¿Dónde está el baño?', 'Tuvalet nerede?'],
    ]),
    Categoria('Comer y beber', Icons.restaurant, [
      ['Una mesa para dos', 'İki kişilik bir masa lütfen'],
      ['El menú, por favor', 'Menü lütfen'],
      ['Agua, por favor', 'Su lütfen'],
      ['Un té, por favor', 'Bir çay lütfen'],
      ['Un café turco, por favor', 'Bir Türk kahvesi lütfen'],
      ['¿Qué recomienda?', 'Ne tavsiye edersiniz?'],
      ['Soy vegetariano/a', 'Vejetaryenim'],
      ['Sin carne, por favor', 'Etsiz lütfen'],
      ['Sin picante, por favor', 'Acısız lütfen'],
      ['Tengo alergia a los frutos secos', 'Kuruyemiş alerjim var'],
      ['Está delicioso', 'Çok lezzetli'],
      ['¿Puede envolverlo para llevar?', 'Paket yapar mısınız?'],
      ['¿Aceptan tarjeta?', 'Kredi kartı kabul ediyor musunuz?'],
      ['La cuenta, por favor', 'Hesap lütfen'],
    ]),
    Categoria('Moverse', Icons.directions_bus, [
      ['¿Dónde está el metro?', 'Metro nerede?'],
      ['¿Dónde está el aeropuerto?', 'Havalimanı nerede?'],
      ['¿Cómo llego a Taksim?', "Taksim'e nasıl giderim?"],
      ['¿Dónde compro la Istanbulkart?', "İstanbulkart'ı nereden alabilirim?"],
      ['¿Puede llamar un taxi?', 'Bir taksi çağırabilir misiniz?'],
      ['A esta dirección, por favor', 'Bu adrese gider misiniz?'],
      ['Use el taxímetro, por favor', 'Taksimetreyi açar mısınız?'],
      ['Aquí me bajo, gracias', 'Burada inebilirim, teşekkürler'],
      ['¿A qué hora sale?', 'Saat kaçta kalkıyor?'],
      ['A la derecha', 'Sağa'],
      ['A la izquierda', 'Sola'],
      ['Todo recto', 'Düz'],
      ['¿Está lejos?', 'Uzak mı?'],
      ['¿Se puede ir caminando?', 'Yürüyerek gidilir mi?'],
    ]),
    Categoria('Compras', Icons.shopping_bag, [
      ['¿Cuánto cuesta?', 'Bu ne kadar?'],
      ['Es muy caro', 'Çok pahalı'],
      ['¿Me hace un descuento?', 'İndirim yapar mısınız?'],
      ['Solo estoy mirando', 'Sadece bakıyorum'],
      ['Me lo llevo', 'Bunu alıyorum'],
      ['¿Tiene otra talla?', 'Başka bedeniniz var mı?'],
      ['¿Puedo pagar con tarjeta?', 'Kartla ödeyebilir miyim?'],
      ['Pago en efectivo', 'Nakit ödeyeceğim'],
      ['¿Me da el vuelto, por favor?', 'Para üstünü alabilir miyim?'],
      ['¿Me da una bolsa?', 'Poşet alabilir miyim?'],
      ['¿Dónde hay un cajero automático?', 'ATM nerede?'],
    ]),
    Categoria('Alojamiento', Icons.hotel, [
      ['Tengo una reserva', 'Rezervasyonum var'],
      ['¿Hay wifi?', 'Wi-Fi var mı?'],
      ['¿Cuál es la clave del wifi?', 'Wi-Fi şifresi nedir?'],
      ['¿A qué hora es el check-out?', 'Çıkış saati kaçta?'],
      ['¿Puede guardar mi equipaje?', 'Bavulumu saklayabilir misiniz?'],
      ['¿Me puede dar una toalla?', 'Havlu alabilir miyim?'],
      ['El aire acondicionado no funciona', 'Klima çalışmıyor'],
      ['No hay agua caliente', 'Sıcak su yok'],
    ]),
    Categoria('Salud y emergencias', Icons.local_hospital, [
      ['¡Ayuda!', 'İmdat!'],
      ['Necesito ayuda', 'Yardıma ihtiyacım var'],
      ['Llame a la policía', 'Polisi çağırın'],
      ['Llame a una ambulancia', 'Ambulans çağırın'],
      ['Necesito un médico', 'Doktora ihtiyacım var'],
      ['Me siento mal', 'Kendimi iyi hissetmiyorum'],
      ['Me duele aquí', 'Burası ağrıyor'],
      ['¿Dónde está el hospital?', 'Hastane nerede?'],
      ['¿Dónde hay una farmacia?', 'Eczane nerede?'],
      ['Me robaron', 'Soyuldum'],
      ['Me robaron el pasaporte', 'Pasaportum çalındı'],
      ['Perdí mi pasaporte', 'Pasaportumu kaybettim'],
      ['Estoy perdido/a', 'Kayboldum'],
      ['¿Alguien habla español?', 'İspanyolca bilen biri var mı?'],
      [
        'Necesito llamar a mi embajada',
        'Büyükelçiliğimi aramam gerekiyor',
      ],
    ]),
    Categoria('Números', Icons.pin, [
      ['Uno', 'Bir'],
      ['Dos', 'İki'],
      ['Tres', 'Üç'],
      ['Cuatro', 'Dört'],
      ['Cinco', 'Beş'],
      ['Seis', 'Altı'],
      ['Siete', 'Yedi'],
      ['Ocho', 'Sekiz'],
      ['Nueve', 'Dokuz'],
      ['Diez', 'On'],
      ['Veinte', 'Yirmi'],
      ['Cincuenta', 'Elli'],
      ['Cien', 'Yüz'],
      ['Mil', 'Bin'],
    ]),
  ];

  Future<void> _hablar(BuildContext context, String texto) async {
    final problema = await Voz.hablar(texto, 'tr-TR');
    if (problema != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(problema)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Image.asset(
            'assets/logo.png',
            height: 150,
            errorBuilder: (context, error, stack) => const SizedBox(height: 8),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text('Proyecto Babel', style: tema.textTheme.headlineMedium),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            'Tu guía de viaje a Estambul, sin internet',
            style: tema.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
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
                Text(
                  '4. Voz: en los ajustes de Google, descarga el reconocimiento '
                  'de voz sin conexión (español y turco) y la voz en turco.',
                ),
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
        const Card(
          child: Padding(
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
        const SizedBox(height: 4),
        const Text('Toca el parlante para escuchar la frase en turco.'),
        const SizedBox(height: 8),
        ..._categorias.map(
          (c) => Card(
            child: ExpansionTile(
              leading: Icon(c.icono),
              title: Text(c.titulo),
              children: c.frases
                  .map(
                    (f) => ListTile(
                      title: Text(f[0]),
                      subtitle: Text(
                        f[1],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.volume_up),
                        tooltip: 'Escuchar en turco',
                        onPressed: () => _hablar(context, f[1]),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pestaña 2: Traductor español <-> turco (ML Kit, funciona sin internet
// después de descargar los idiomas una vez). Con voz: habla y escucha.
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
  final SpeechToText _voz = SpeechToText();
  OnDeviceTranslator? _traductor;

  bool _esATurco = true; // true: español -> turco
  String _resultado = '';
  bool _traduciendo = false;
  bool _descargando = false;
  bool _escuchando = false;
  bool _vozLista = false;
  List<String> _cola = []; // códigos de idioma de voz que faltan por probar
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
    _voz.cancel();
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
      bool ok = false;
      try {
        final es = await _modelos.downloadModel(
          TranslateLanguage.spanish.bcpCode,
          isWifiRequired: false,
        );
        final tr = await _modelos.downloadModel(
          TranslateLanguage.turkish.bcpCode,
          isWifiRequired: false,
        );
        ok = es && tr;
      } catch (_) {
        // Plan B: traducir una palabra obliga al traductor a bajar los idiomas.
        final prueba = OnDeviceTranslator(
          sourceLanguage: TranslateLanguage.spanish,
          targetLanguage: TranslateLanguage.turkish,
        );
        final r = await prueba.translateText('hola');
        await prueba.close();
        ok = r.isNotEmpty;
      }
      if (!mounted) return;
      setState(() => _modelosListos = ok);
      _mensaje(
        ok
            ? 'Listo. El traductor ya funciona sin internet.'
            : 'No se pudo descargar uno de los idiomas.',
      );
    } catch (e) {
      _mensaje('No se pudo descargar: $e');
    } finally {
      if (mounted) setState(() => _descargando = false);
    }
  }

  Future<void> _traducir({bool hablar = false}) async {
    final texto = _entrada.text.trim();
    if (texto.isEmpty || _traduciendo) return;
    setState(() {
      _traduciendo = true;
      _resultado = '';
    });
    try {
      final r = await _traductor!.translateText(texto);
      if (!mounted) return;
      setState(() {
        _resultado = r;
        _modelosListos = true;
      });
      if (hablar) await _leerResultado();
    } catch (e) {
      _mensaje('No se pudo traducir. ¿Descargaste los idiomas? ($e)');
    } finally {
      if (mounted) setState(() => _traduciendo = false);
    }
  }

  Future<void> _leerResultado() async {
    if (_resultado.isEmpty) return;
    final problema = await Voz.hablar(
      _resultado,
      _esATurco ? 'tr-TR' : 'es-ES',
    );
    if (problema != null) _mensaje(problema);
  }

  /// Lista los códigos de idioma que acepta el reconocedor de voz del
  /// teléfono: primero el preferido (por ejemplo es_CL) y luego los parecidos.
  List<String> _candidatos(
    List<LocaleName> locales,
    String prefijo,
    String preferido,
  ) {
    String normal(String s) => s.replaceAll('-', '_').toLowerCase();
    final ids = <String>[];
    for (final l in locales) {
      if (normal(l.localeId) == preferido) ids.add(l.localeId);
    }
    for (final l in locales) {
      final id = normal(l.localeId);
      if ((id == prefijo || id.startsWith('${prefijo}_')) &&
          !ids.contains(l.localeId)) {
        ids.add(l.localeId);
      }
    }
    return ids.take(3).toList();
  }

  String _textoErrorVoz(String error) {
    switch (error) {
      case 'error_language_unavailable':
      case 'error_language_not_supported':
        return 'Tu teléfono no tiene el reconocimiento de voz de este idioma '
            'para usar sin internet. Descárgalo en los ajustes de voz de '
            'Google (busca "reconocimiento de voz sin conexión").';
      case 'error_network':
      case 'error_network_timeout':
        return 'Sin internet no se pudo reconocer la voz. Descarga el '
            'reconocimiento de voz sin conexión en los ajustes de Google.';
      case 'error_no_match':
        return 'No te entendí. Intenta de nuevo, más cerca del micrófono.';
      case 'error_speech_timeout':
        return 'No escuché nada. Toca el micrófono y habla.';
      case 'error_permission':
        return 'Falta el permiso de micrófono. Dalo en los ajustes del teléfono.';
      default:
        return 'Micrófono: $error';
    }
  }

  void _alErrorDeVoz(String error) {
    if (error == 'error_language_unavailable' && _cola.isNotEmpty) {
      // Probar con el siguiente idioma parecido (por ejemplo es_ES si es_CL no está).
      Future.delayed(const Duration(milliseconds: 300), _empezarAEscuchar);
      return;
    }
    if (mounted) setState(() => _escuchando = false);
    _mensaje(_textoErrorVoz(error));
  }

  Future<void> _escuchar() async {
    if (_escuchando) {
      await _voz.stop();
      if (mounted) setState(() => _escuchando = false);
      return;
    }
    try {
      if (!_vozLista) {
        _vozLista = await _voz.initialize(
          onError: (e) => _alErrorDeVoz(e.errorMsg),
          onStatus: (estado) {
            if ((estado == 'done' || estado == 'notListening') && mounted) {
              setState(() => _escuchando = false);
            }
          },
        );
      }
      if (!_vozLista) {
        _mensaje(
          'No se pudo activar el micrófono. Revisa que la app tenga permiso '
          'de micrófono y que el teléfono tenga el reconocimiento de voz de Google.',
        );
        return;
      }
      final locales = await _voz.locales();
      _cola = _esATurco
          ? _candidatos(locales, 'es', 'es_cl')
          : _candidatos(locales, 'tr', 'tr_tr');
      if (_cola.isEmpty && !_esATurco) {
        _mensaje(_textoErrorVoz('error_language_unavailable'));
        return;
      }
      await _empezarAEscuchar();
    } catch (e) {
      if (mounted) setState(() => _escuchando = false);
      _mensaje('No se pudo usar el micrófono: $e');
    }
  }

  Future<void> _empezarAEscuchar() async {
    if (!mounted) return;
    final idioma = _cola.isNotEmpty ? _cola.removeAt(0) : null;
    setState(() => _escuchando = true);
    await _voz.listen(
      localeId: idioma,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      onResult: (r) {
        if (!mounted) return;
        setState(() => _entrada.text = r.recognizedWords);
        if (r.finalResult) {
          setState(() => _escuchando = false);
          _traducir(hablar: true);
        }
      },
    );
  }

  Future<void> _invertir() async {
    if (_escuchando) {
      await _voz.stop();
    }
    if (!mounted) return;
    setState(() {
      _esATurco = !_esATurco;
      _escuchando = false;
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _entrada,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: 'Escribe en $origen',
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _escuchar,
              icon: Icon(_escuchando ? Icons.stop : Icons.mic),
              tooltip: _escuchando ? 'Detener' : 'Hablar',
            ),
          ],
        ),
        if (_escuchando)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Escuchando... habla en $origen',
              style: tema.textTheme.bodyMedium,
            ),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _traduciendo ? null : () => _traducir(),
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
                    onPressed: _leerResultado,
                    icon: const Icon(Icons.volume_up),
                    tooltip: 'Escuchar',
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
          'Toca el micrófono y habla: la traducción se escucha sola. Sin '
          'internet, la voz solo funciona si descargaste los idiomas de voz '
          'de Google en tu teléfono.',
          style: tema.textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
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
  const Lugar(
    this.nombre,
    this.categoria,
    this.punto, {
    this.icono,
    this.busqueda,
    this.aproximada = false,
  });

  final String nombre;
  final String categoria;
  final LatLng punto;
  final IconData? icono;

  /// Texto para buscar el lugar por nombre en Google Maps (más exacto).
  final String? busqueda;

  /// true si la posición del pin es aproximada.
  final bool aproximada;
}

class PaginaMapa extends StatefulWidget {
  const PaginaMapa({super.key});

  @override
  State<PaginaMapa> createState() => _PaginaMapaState();
}

class _PaginaMapaState extends State<PaginaMapa> {
  static const String _misLugares = 'Mis lugares';
  static const String _emergencia = 'Emergencia';

  // Posiciones aproximadas. Para la ubicación exacta, cada lugar tiene el
  // botón "Abrir en Google Maps".
  static const List<Lugar> _lugares = [
    Lugar(
      'Policía turística (Sultanahmet)',
      _emergencia,
      LatLng(41.0066, 28.9764),
      icono: Icons.local_police,
      busqueda: 'Turizm Polisi Sultanahmet İstanbul',
      aproximada: true,
    ),
    Lugar(
      'Hospital Americano (Nişantaşı)',
      _emergencia,
      LatLng(41.0523, 28.9930),
      icono: Icons.local_hospital,
      busqueda: 'Amerikan Hastanesi Nişantaşı İstanbul',
      aproximada: true,
    ),
    Lugar(
      'Consulado honorario de Chile (Maslak)',
      _emergencia,
      LatLng(41.1100, 29.0200),
      icono: Icons.flag,
      busqueda: 'Aksoy Plaza Ahi Evran Maslak İstanbul',
      aproximada: true,
    ),
    Lugar(
      'Embajada de Chile (Ankara)',
      _emergencia,
      LatLng(39.8931, 32.8712),
      icono: Icons.account_balance,
      busqueda: 'Şili Büyükelçiliği Ankara',
      aproximada: true,
    ),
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
    Lugar(
      'Aeropuerto de Estambul (IST)',
      'Transporte',
      LatLng(41.2753, 28.7519),
    ),
    Lugar(
      'Aeropuerto Sabiha Gökçen (SAW)',
      'Transporte',
      LatLng(40.8986, 29.3092),
    ),
    Lugar('Estación Sirkeci', 'Transporte', LatLng(41.0150, 28.9770)),
    Lugar('Estación Haydarpaşa', 'Transporte', LatLng(41.0021, 29.0194)),
  ];

  final MapController _mapa = MapController();
  final List<Lugar> _mios = [];
  LatLng? _miPunto;
  StreamSubscription<Position>? _suscripcion;

  @override
  void initState() {
    super.initState();
    _cargarMios();
    _ubicacionSilenciosa();
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  // --- Mis lugares guardados -------------------------------------------------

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
            labelText: 'Nombre (ej: Hotel)',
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

  // --- Mi ubicación ----------------------------------------------------------

  /// Si el permiso ya fue dado antes, muestra la ubicación sin preguntar nada.
  Future<void> _ubicacionSilenciosa() async {
    try {
      final servicio = await Geolocator.isLocationServiceEnabled();
      final permiso = await Geolocator.checkPermission();
      if (!servicio ||
          (permiso != LocationPermission.whileInUse &&
              permiso != LocationPermission.always)) {
        return;
      }
      _seguirUbicacion();
    } catch (_) {
      // Sin ubicación: no pasa nada.
    }
  }

  void _seguirUbicacion() {
    _suscripcion?.cancel();
    _suscripcion = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen(
      (pos) {
        if (!mounted) return;
        setState(() => _miPunto = LatLng(pos.latitude, pos.longitude));
      },
      onError: (_) {},
    );
  }

  Future<void> _irAMiUbicacion() async {
    try {
      final servicio = await Geolocator.isLocationServiceEnabled();
      if (!servicio) {
        _mensaje('Activa la ubicación (GPS) de tu teléfono.');
        return;
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        _mensaje(
          'Sin permiso de ubicación. Puedes darlo en los ajustes del teléfono.',
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      final punto = LatLng(pos.latitude, pos.longitude);
      setState(() => _miPunto = punto);
      _mapa.move(punto, 16);
      _seguirUbicacion();
    } catch (e) {
      _mensaje('No se pudo obtener tu ubicación: $e');
    }
  }

  // --- Google Maps -----------------------------------------------------------

  Future<void> _abrirUrl(String direccion) async {
    try {
      final ok = await launchUrl(
        Uri.parse(direccion),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) _mensaje('No se pudo abrir Google Maps');
    } catch (_) {
      _mensaje('No se pudo abrir Google Maps');
    }
  }

  Future<void> _abrirLugar(Lugar l) {
    final consulta = l.busqueda ?? '${l.punto.latitude},${l.punto.longitude}';
    return _abrirUrl(
      'https://www.google.com/maps/search/?api=1&query='
      '${Uri.encodeComponent(consulta)}',
    );
  }

  /// Busca en Google Maps (necesita internet) lo más cercano a ti.
  Future<void> _buscarCerca(String consulta) {
    return _abrirUrl(
      'https://www.google.com/maps/search/?api=1&query='
      '${Uri.encodeComponent(consulta)}',
    );
  }

  // --- Pantalla --------------------------------------------------------------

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
            if (lugar.aproximada)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'La posición del pin es aproximada. Toca el botón para ver '
                  'la ubicación exacta en Google Maps (necesita internet).',
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _abrirLugar(lugar);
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
    if (lugar.categoria == _emergencia) {
      // Los lugares de emergencia llevan su nombre escrito bajo el pin.
      return Marker(
        point: lugar.punto,
        width: 150,
        height: 78,
        child: GestureDetector(
          onTap: () => _mostrarLugar(lugar),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                lugar.icono ?? Icons.emergency,
                color: Colors.red.shade700,
                size: 34,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xE6FFFFFF),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  lugar.nombre,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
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
          color: esMio ? Colors.blue : Colors.deepOrange,
        ),
      ),
    );
  }

  Widget _chipCerca(String texto, IconData icono, String consulta) {
    return ActionChip(
      avatar: Icon(icono, size: 18),
      label: Text(texto),
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      onPressed: () => _buscarCerca(consulta),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todos = [..._lugares, ..._mios];
    final chips = <Widget>[
      _chipCerca('Hospital cerca', Icons.local_hospital, 'hastane'),
      _chipCerca('Policía cerca', Icons.local_police, 'polis karakolu'),
      _chipCerca('Farmacia cerca', Icons.medication, 'eczane'),
      ...todos.map(
        (l) => ActionChip(
          label: Text(l.nombre),
          onPressed: () => _mapa.move(l.punto, 16),
        ),
      ),
    ];
    final marcadores = todos.map(_marcador).toList();
    final yo = _miPunto;
    if (yo != null) {
      marcadores.add(
        Marker(
          point: yo,
          width: 26,
          height: 26,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(color: Colors.black38, blurRadius: 4),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            itemCount: chips.length,
            separatorBuilder: (context, i) => const SizedBox(width: 8),
            itemBuilder: (context, i) => chips[i],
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
                  minZoom: 5,
                  maxZoom: 18,
                  onLongPress: (posicion, punto) => _agregarLugar(punto),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.estambul.estambul_app',
                  ),
                  MarkerLayer(markers: marcadores),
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
              Positioned(
                right: 12,
                bottom: 36,
                child: FloatingActionButton.small(
                  onPressed: _irAMiUbicacion,
                  tooltip: 'Mi ubicación',
                  child: const Icon(Icons.my_location),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'El punto azul eres tú (necesita el GPS). Mantén presionado el mapa '
            'para guardar un lugar. Las zonas que veas con internet quedan '
            'guardadas. Los pines son aproximados.',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}
