# PertoDeMim — Assistente de Lugares Próximos com IA

Aplicativo mobile Flutter que combina **geolocalização real**, **mapas interativos**,
busca de pontos de interesse no OpenStreetMap, **rotas**, **clima**, **histórico** e
**inteligência artificial** (Google Gemini) — tudo usando apenas serviços **gratuitos
e sem cartão de crédito**.

---

## Como inserir a chave do Gemini e rodar

### 1. Obtenha a chave gratuita do Google Gemini

Acesse **https://aistudio.google.com/app/apikey**, faça login com uma conta Google
e crie uma chave de API (tier gratuito, sem cartão).

### 2. Insira a chave no arquivo `.env`

Edite o arquivo `.env` na raiz do projeto:

```
GEMINI_API_KEY=SUA_CHAVE_AQUI
```

> Sem chave válida o app **não trava**: mapa, POIs, rotas e clima continuam
> funcionando; as funções de IA entram em modo fallback com dados reais/estáticos.

### 3. Instale as dependências

```bash
flutter pub get
```

### 4. Rode no dispositivo Android

Conecte o aparelho (USB debugging ativo) e execute:

```bash
flutter run
```

### Gerar APK de release

```bash
flutter build apk --release
# APK: build/app/outputs/flutter-apk/app-release.apk
```

---

## Roteiro de demonstração — 1 minuto

| Passo | O que fazer | Critério demonstrado |
|---|---|---|
| **1** | Abrir o app → aparece o onboarding de 4 telas → toque "Começar" | Responsividade / UX |
| **2** | O app solicita permissão de localização → aceite → mapa abre centralizado na posição atual com marcador azul "Você está aqui" | Geolocalização + Mapa |
| **3** | Na aba **Mapa**: toque no chip "Restaurantes" → marcadores coloridos aparecem ao redor; toque num marcador → card com nome, distância e botão "Rota" | Propósito real da localização |
| **4** | Toque em "Rota" → polyline desenhada no mapa com distância e tempo estimado | Mapa interativo |
| **5** | Vá para a aba **Explorar** → selecione "Cafés", arraste o slider de raio, escreva "lugar tranquilo pra trabalhar" e toque **Buscar com IA** → cards com nome, distância e justificativa da IA | Integração IA + dados reais |
| **6** | Toque em um card → diálogo para avaliar → IA analisa prós e contras | IA contextual |
| **7** | Vá para a aba **Assistente** → envie "O que tem perto de mim pra comer barato?" → IA responde considerando localização e horário | Chat com IA |
| **8** | Aba **Alertas** → clima atual + previsão horária + alertas gerados por IA | API de clima + IA |
| **9** | Aba **Histórico** → toque "Iniciar registro", ande alguns metros, "Parar" → trajeto salvo; toque "Ver no mapa" → minimap com polyline do trajeto | Persistência local |
| **10** | Desligue o Wi-Fi / negue localização → app exibe mensagens amigáveis, nunca trava | Estabilidade |

---

## Abas do app

| Aba | Funcionalidade |
|---|---|
| **Mapa** | Posição real, POIs por categoria (chips), busca livre por nome, rotas com alternativas (OSRM), check-in, botão recentralizar |
| **Explorar** | Recomendações ranqueadas pela IA, sugestões de atividades por contexto/horário, análise de avaliações (prós e contras) |
| **Assistente** | Chat contextual com Gemini (considera localização e hora), histórico de mensagens, indicador "digitando" |
| **Alertas** | Clima real (Open-Meteo) com previsão horária + alertas de segurança/promoção gerados pela IA |
| **Histórico** | Registro de trajetos percorridos com GPS, check-ins salvos, previsão de melhores horários pela IA |

---

## Como cada critério é atendido

| Critério | Como é atendido |
|---|---|
| **1. Responsividade e usabilidade (2,5)** | Material 3 com `AppTheme` central, claro/escuro automático, `ListView`/`Wrap`/`Expanded` sem overflow, estados ricos (loading, vazio educativo, erro + "tentar de novo"), onboarding de 4 telas, microinterações animadas |
| **2. Geolocalização com mapa e propósito (2,5)** | `geolocator` + `flutter_map`/OSM; marcador do usuário; POIs reais por categoria com ícones e distância calculada; rotas OSRM com alternativas desenhadas como polyline; registro de trajeto ao vivo; a localização alimenta busca, rotas, clima e IA |
| **3. Integração com IA (2,5)** | IA usada em 5 frentes: recomendações ranqueadas com justificativa, sugestões de atividades, análise de avaliações (prós/contras), chat contextual e alertas. Respostas em **JSON estruturado** com parsing seguro (try/catch + remoção de cercas markdown) e fallback se a resposta vier malformada |
| **4. Funcionamento geral (2,5)** | Tratamento de erro em toda chamada de rede e permissão; fallback em todos os pontos de IA; nunca trava; sem chaves hardcoded; `flutter analyze` zero issues |

---

## Serviços usados (todos gratuitos, sem billing)

| Recurso | Serviço | Chave? |
|---|---|---|
| Mapa | OpenStreetMap (tiles) via `flutter_map` | Não |
| Localização | `geolocator` | Não |
| POIs reais | Overpass API (OSM) | Não |
| Rotas + alternativas | OSRM público | Não |
| Clima | Open-Meteo | Não |
| IA | Google Gemini `gemini-2.5-flash` (endpoint OpenAI-compatível) | **Sim** (`.env`) |
| Persistência local | `shared_preferences` | Não |

> **Sobre trânsito:** trânsito em tempo real não existe em APIs gratuitas. O app
> **não finge** dados ao vivo — usa OSRM para distância/tempo reais e exibe uma
> "Sugestão de horário (estimativa, não trânsito ao vivo)", rotulada honestamente.

---

## Estrutura do projeto

```
lib/
  main.dart                       # MultiProvider, tema claro/escuro, onboarding -> shell
  theme/
    app_theme.dart                # Sistema de design (cores, espaços, raios)
  models/
    place.dart                    # Lugar + ícone por categoria
    chat_message.dart             # Mensagem do chat
    check_in.dart                 # Check-in (JSON)
    track.dart                    # Trajeto percorrido (JSON)
    weather_info.dart             # Clima + previsão + alertas visuais
    route_option.dart             # Rota OSRM (distância/tempo/pontos)
  services/
    location_service.dart         # GPS + permissões
    overpass_service.dart         # POIs reais (OSM)
    routing_service.dart          # Rotas OSRM + alternativas
    weather_service.dart          # Clima Open-Meteo
    ai_service.dart               # Gemini: recomendações, atividades, reviews, alertas, chat
    storage_service.dart          # shared_preferences (onboarding, check-ins, trajetos)
  providers/
    location_provider.dart        # Posição compartilhada entre abas
    map_provider.dart             # POIs, seleção, rotas
    explore_provider.dart         # Recomendações + atividades + reviews (com fallback)
    chat_provider.dart            # Histórico de chat
    alerts_provider.dart          # Clima + alertas IA (com fallback)
    history_provider.dart         # Check-ins, trajetos, previsão IA
  screens/
    onboarding_screen.dart        # 4 telas de introdução
    main_shell.dart               # Bottom nav + IndexedStack
    tabs/
      map_tab.dart                # Aba Mapa
      explore_tab.dart            # Aba Explorar
      assistant_tab.dart          # Aba Assistente (chat)
      alerts_tab.dart             # Aba Alertas
      history_tab.dart            # Aba Histórico
  widgets/
    map_view.dart                 # Wrapper flutter_map (markers + polylines)
    place_card.dart               # Card de lugar com badge de distância
    states.dart                   # LoadingState / EmptyState / ErrorStateView
    location_gate.dart            # Guard de permissão/loading por aba
```

---

## Checklist de funcionamento

- [x] App abre com onboarding na primeira vez
- [x] Navega entre 5 abas mantendo estado (`IndexedStack`)
- [x] Mapa mostra posição real e lugares por categoria
- [x] Toque no marcador abre detalhes com "Rota" e "Check-in"
- [x] Rota desenhada com alternativas + sugestão de horário
- [x] Explorar chama a IA e exibe recomendações justificadas
- [x] Assistente conversa com contexto de localização e horário
- [x] Alertas mostra clima real + alertas contextuais da IA
- [x] Histórico registra trajetos, check-ins e gera previsão por IA
- [x] Sem internet / permissão negada / chave vazia → mensagens amigáveis, zero crash
- [x] `flutter analyze` zero issues
