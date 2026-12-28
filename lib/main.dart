// Hino Pentecostal — Hinos e Louvores Offline (Império Digital)
// Linha pentecostal: hinos clássicos de culto, letra grande, sem internet.
// Base de código aberto: Cameroon Hymnal (MIT), reescrito em pt-BR.
// Sem propaganda, sem assinatura, sem conta: os hinos ficam no aparelho.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/hinos.dart';

const String kNomeApp = 'Hino Pentecostal';
const String kDoacaoUrl =
    'https://www.doativa.com/ajude-a-manter-o-orcamento-rapido-gratis-para-autonomos';
const Color kRoxo = Color(0xFF7C3AED);

class AjustesProvider with ChangeNotifier {
  ThemeMode tema = ThemeMode.system;
  double tamanhoLetra = 19;
  Set<int> favoritos = {};

  AjustesProvider() {
    _carregar();
  }

  Future<void> _carregar() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('tema') ?? 'automatico';
    tema = t == 'claro'
        ? ThemeMode.light
        : t == 'escuro'
            ? ThemeMode.dark
            : ThemeMode.system;
    tamanhoLetra = p.getDouble('tamanho_letra') ?? 19;
    favoritos =
        (p.getStringList('favoritos') ?? []).map(int.parse).toSet();
    notifyListeners();
  }

  Future<void> definirTema(ThemeMode modo) async {
    tema = modo;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'tema',
        modo == ThemeMode.light
            ? 'claro'
            : modo == ThemeMode.dark
                ? 'escuro'
                : 'automatico');
  }

  Future<void> definirTamanho(double v) async {
    tamanhoLetra = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble('tamanho_letra', v);
  }

  bool ehFavorito(int numero) => favoritos.contains(numero);

  Future<void> alternarFavorito(int numero) async {
    favoritos.contains(numero)
        ? favoritos.remove(numero)
        : favoritos.add(numero);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
        'favoritos', favoritos.map((e) => e.toString()).toList());
  }
}

String semAcento(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  var r = s.toLowerCase();
  for (var i = 0; i < de.length; i++) {
    r = r.replaceAll(de[i], para[i]);
  }
  return r;
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ChangeNotifierProvider(
    create: (_) => AjustesProvider(),
    child: const HinarioApp(),
  ));
}

class HinarioApp extends StatelessWidget {
  const HinarioApp({super.key});

  ThemeData _tema(Brightness brilho) {
    final esquema = ColorScheme.fromSeed(seedColor: kRoxo, brightness: brilho);
    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      fontFamily: 'Lato',
      appBarTheme: AppBarTheme(
        backgroundColor: esquema.surface,
        foregroundColor: esquema.onSurface,
        centerTitle: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ajustes = context.watch<AjustesProvider>();
    return MaterialApp(
      title: kNomeApp,
      debugShowCheckedModeBanner: false,
      theme: _tema(Brightness.light),
      darkTheme: _tema(Brightness.dark),
      themeMode: ajustes.tema,
      home: const TelaInicial(),
    );
  }
}

class CartaoDoacao extends StatelessWidget {
  const CartaoDoacao({super.key});

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Card(
      color: cores.primaryContainer,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => launchUrl(Uri.parse(kDoacaoUrl),
            mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Text('❤️', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Apoiar o app ❤️',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const Text(
                        'Sem propaganda no culto e sem mensalidade. '
                        'Se este hino pentecostal abençoa sua igreja, '
                        'doe R\$ 5, R\$ 10 ou R\$ 15 na campanha única '
                        'da Império Digital e mantenha ele grátis para todos. '
                        'Toque aqui ou aponte a câmera para o QR Code.'),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: QrImageView(
                  data: kDoacaoUrl,
                  size: 72,
                  backgroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TelaInicial extends StatefulWidget {
  const TelaInicial({super.key});

  @override
  State<TelaInicial> createState() => _TelaInicialState();
}

class _TelaInicialState extends State<TelaInicial> {
  String _busca = '';
  String? _categoria;
  bool _soFavoritos = false;

  List<Hino> get _filtrados {
    final ajustes = context.read<AjustesProvider>();
    final q = semAcento(_busca.trim());
    return hinos.where((h) {
      if (_soFavoritos && !ajustes.ehFavorito(h.numero)) return false;
      if (_categoria != null && h.categoria != _categoria) return false;
      if (q.isEmpty) return true;
      return h.numero.toString() == q ||
          semAcento(h.titulo).contains(q) ||
          semAcento(h.letra).contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AjustesProvider>();
    final categorias = <String>{for (final h in hinos) h.categoria}.toList();
    final lista = _filtrados;
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('assets/branding/icon-1024.png',
                semanticLabel: 'Logo da Império Digital'),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hino Pentecostal',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Hinos pentecostais offline grátis • Império Digital 👑',
                style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Favoritos',
            icon: Icon(_soFavoritos ? Icons.favorite : Icons.favorite_border),
            onPressed: () => setState(() => _soFavoritos = !_soFavoritos),
          ),
          IconButton(
            tooltip: 'Ajustes',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const TelaAjustes())),
          ),
        ],
      ),
      body: Column(
        children: [
          const CartaoDoacao(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SearchBar(
              hintText: 'Buscar por número, título ou trecho da letra',
              leading: const Icon(Icons.search),
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: ChoiceChip(
                    label: const Text('Todos'),
                    selected: _categoria == null,
                    onSelected: (_) => setState(() => _categoria = null),
                  ),
                ),
                for (final c in categorias)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: _categoria == c,
                      onSelected: (_) => setState(() => _categoria = c),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: lista.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'Nenhum hino encontrado.\nTente outro número ou trecho da letra.',
                          textAlign: TextAlign.center),
                    ),
                  )
                : ListView.builder(
                    itemCount: lista.length,
                    itemBuilder: (context, i) {
                      final h = lista[i];
                      final ajustes = context.watch<AjustesProvider>();
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: kRoxo,
                          foregroundColor: Colors.white,
                          child: Text('${h.numero}'),
                        ),
                        title: Text(h.titulo,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${h.categoria} • ${h.autor}'),
                        trailing: IconButton(
                          tooltip: 'Favoritar',
                          icon: Icon(
                            ajustes.ehFavorito(h.numero)
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: ajustes.ehFavorito(h.numero)
                                ? Colors.red
                                : null,
                          ),
                          onPressed: () =>
                              ajustes.alternarFavorito(h.numero),
                        ),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => TelaHino(hino: h))),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class TelaHino extends StatelessWidget {
  final Hino hino;
  const TelaHino({super.key, required this.hino});

  @override
  Widget build(BuildContext context) {
    final ajustes = context.watch<AjustesProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text('${hino.numero} • ${hino.titulo}'),
        actions: [
          IconButton(
            tooltip: 'Diminuir a letra',
            icon: const Icon(Icons.text_decrease),
            onPressed: () => ajustes.definirTamanho(
                (ajustes.tamanhoLetra - 2).clamp(14, 34)),
          ),
          IconButton(
            tooltip: 'Aumentar a letra',
            icon: const Icon(Icons.text_increase),
            onPressed: () => ajustes.definirTamanho(
                (ajustes.tamanhoLetra + 2).clamp(14, 34)),
          ),
          IconButton(
            tooltip: 'Favoritar',
            icon: Icon(ajustes.ehFavorito(hino.numero)
                ? Icons.favorite
                : Icons.favorite_border),
            onPressed: () => ajustes.alternarFavorito(hino.numero),
          ),
          IconButton(
            tooltip: 'Compartilhar',
            icon: const Icon(Icons.share),
            onPressed: () => Share.share(
                '${hino.numero} - ${hino.titulo}\n\n${hino.letra}\n\n'
                '— Hino Pentecostal (hinos e louvores offline, grátis), Império Digital'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(hino.titulo,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontFamily: 'Merriweather', fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('${hino.categoria} • ${hino.autor}',
              style: Theme.of(context).textTheme.bodyMedium),
          const Divider(height: 32),
          SelectableText(
            hino.letra,
            style: TextStyle(
              fontFamily: 'Merriweather',
              fontSize: ajustes.tamanhoLetra,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Texto tradicional em domínio público (${hino.fonte}). '
            'Confira com o hinário da sua igreja: pequenas diferenças de '
            'versão são comuns entre denominações.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const CartaoDoacao(),
        ],
      ),
    );
  }
}

class TelaAjustes extends StatelessWidget {
  const TelaAjustes({super.key});

  @override
  Widget build(BuildContext context) {
    final ajustes = context.watch<AjustesProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        children: [
          const CartaoDoacao(),
          const ListTile(
            title: Text('Tema'),
            subtitle: Text('Claro, escuro ou automático (segue o celular)'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode),
                    label: Text('Claro')),
                ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto),
                    label: Text('Automático')),
                ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode),
                    label: Text('Escuro')),
              ],
              selected: {ajustes.tema},
              onSelectionChanged: (s) => ajustes.definirTema(s.first),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            title: const Text('Tamanho da letra dos hinos'),
            subtitle: Text('${ajustes.tamanhoLetra.round()}'),
          ),
          Slider(
            value: ajustes.tamanhoLetra,
            min: 14,
            max: 34,
            divisions: 10,
            label: '${ajustes.tamanhoLetra.round()}',
            onChanged: ajustes.definirTamanho,
          ),
          const Divider(),
          ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/branding/icon-1024.png',
                  width: 40,
                  height: 40,
                  semanticLabel: 'Logo da Império Digital'),
            ),
            title: Text('Hino Pentecostal — Império Digital'),
            subtitle: Text(
                'Hinos e louvores da linha pentecostal, clássicos em '
                'domínio público, em português, '
                'sem internet, sem propaganda e sem mensalidade. '
                'Não é o hinário oficial de nenhuma denominação.'),
          ),
          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('Código aberto e créditos'),
            subtitle: const Text(
                'Base Cameroon Hymnal (licença MIT), reescrito em pt-BR '
                'pela Império Digital. Fontes Lato e Merriweather (OFL).'),
            onTap: () => launchUrl(
                Uri.parse(
                    'https://github.com/imperio-digital-studio/hinario-da-igreja'),
                mode: LaunchMode.externalApplication),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacidade'),
            subtitle: const Text(
                'Sem conta e sem rastreamento. Favoritos e ajustes '
                'ficam só neste aparelho.'),
          ),
        ],
      ),
    );
  }
}
