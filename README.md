# SportsHub

Bot de esportes para o Discord, desenvolvido em Elixir para a disciplina de Programação Funcional. Permite consultar partidas de CS2, classificações de futebol, jogos de basquete, próximas partidas de clubes e salvar times favoritos.

## Tecnologias

- Elixir 1.20 e Erlang/OTP compatível
- Nostrum: comunicação com o Discord
- HTTPoison: requisições HTTP
- Jason: leitura e escrita de JSON
- GenServer: gerenciamento e persistência dos favoritos

## Como executar

### 1. Instalar as dependências

Com Elixir e Erlang instalados, abra o terminal na pasta do projeto (onde está o arquivo `mix.exs`). Se estiver usando o ZIP da entrega, entre na pasta `codigo/`.

```bash
mix local.hex --force
mix local.rebar --force
mix deps.get
```

### 2. Configurar as credenciais

```bash
cp .env.example .env
```

Preencha o arquivo `.env` com suas credenciais. No Discord Developer Portal, habilite a opção **Message Content Intent** e adicione o bot ao servidor.

### 3. Iniciar o bot

```bash
bash iniciar.sh
```

Para testar, envie `!favorito listar` em um canal do Discord.
## Comandos

| Comando | Descrição |
| --- | --- |
| `!cs2` | Mostra até cinco próximas partidas de Counter-Strike 2. |
| `!classificacao PL` | Mostra a classificação de uma competição de futebol. |
| `!jogos nba hoje` | Mostra os jogos de basquete da liga e do dia escolhidos. |
| `!proximo futebol Lille` | Busca a próxima partida do clube informado. |
| `!favorito adicionar Palmeiras` | Adiciona um clube aos favoritos do usuário. |
| `!favorito listar` | Mostra os clubes favoritos do usuário. |
| `!favorito remover Palmeiras` | Remove um clube dos favoritos do usuário. |

O comando `!jogos` recebe dois parâmetros: a liga (`nba` ou `wnba`) e o dia (`ontem`, `hoje` ou `amanha`). O bot utiliza o horário de Brasília (UTC−3) para determinar o dia e exibir os horários. Para jogos finalizados, mostra o placar.

Exemplos de classificação: `!classificacao PL` (Inglaterra), `!classificacao PD` (Espanha) e `!classificacao BL1` (Alemanha), conforme as competições disponíveis na API.

Se não houver partidas disponíveis para a data consultada, o bot informa que nenhum jogo foi encontrado.

O comando `!proximo futebol` combina duas APIs: primeiro consulta o Wikidata para identificar o clube e utiliza o nome retornado para localizar o time e consultar seu calendário na ESPN. A busca abrange os campeonatos inglês, francês, espanhol, alemão, italiano e brasileiro, dependendo da correspondência do nome entre as APIs.

## APIs utilizadas

| API | Utilização |
| --- | --- |
| PandaScore | Próximas partidas de CS2. |
| football-data.org | Classificações de competições de futebol. |
| API Ninjas | Jogos de NBA e WNBA. |
| Wikidata | Busca do nome do clube de futebol. |
| ESPN | Consulta da próxima partida do clube. |


## Organização do projeto

Os módulos estão na pasta `lib/meu_bot/`:

| Arquivo | Responsabilidade |
| --- | --- |
| `application.ex` | Inicia o supervisor, o Consumer e o Store. |
| `consumer.ex` | Recebe mensagens do Discord, identifica os comandos por pattern matching e envia as respostas. |
| `commands.ex` | Executa as funcionalidades e formata as mensagens. |
| `api.ex` | Faz requisições HTTP e interpreta os dados das APIs. |
| `store.ex` | Gerencia os favoritos de cada usuário com GenServer. |

O arquivo `config/runtime.exs` configura a conexão do bot com o Discord usando o token da variável de ambiente. O arquivo `lib/meu_bot.ex` contém apenas a função de exemplo gerada pelo Mix e não participa das funcionalidades do bot.

## Persistência

O módulo Store mantém os favoritos em um mapa, utilizando o ID de cada usuário do Discord para separar seus dados.

Ao adicionar ou remover um favorito, o estado atualizado é salvo no arquivo `favoritos.json`. Quando o bot é iniciado novamente, o GenServer carrega os dados desse arquivo. Se o arquivo ainda não existir, começa com um mapa vazio.

## Testes

Para executar o teste e o doctest de exemplo gerados pelo Mix, sem conectar ao Discord:

```bash
mix test --no-start
```

Para demonstrar a persistência do bot, use `!favorito adicionar Palmeiras`, reinicie o bot e execute `!favorito listar`. Os favoritos devem continuar disponíveis. Os comandos esportivos devem ser testados com as credenciais configuradas e conexão à internet.
