defmodule MeuBot.Commands do
  alias MeuBot.Api
  alias MeuBot.Store

  def cs2 do
    case Api.proximas_partidas_cs2() do
      {:ok, partidas} when is_list(partidas) ->
        mensagens =
          partidas
          |> Enum.filter(fn partida -> Api.futura?(partida["begin_at"]) end)
          |> Enum.sort_by(fn partida -> Api.data_hora(partida["begin_at"]) end, DateTime)
          |> Enum.take(5)
          |> Enum.map(&formatar_partida/1)

        if mensagens == [] do
          "Nenhuma partida futura de CS2 encontrada."
        else
          Enum.join(mensagens, "\n\n")
        end

      {:error, _} ->
        "Não foi possível consultar as partidas de CS2."

      _ ->
        "A API retornou um formato inesperado."
    end
  end

  defp formatar_partida(partida) do
    equipes =
      (partida["opponents"] || [])
      |> Enum.map(fn item -> get_in(item, ["opponent", "name"]) || "A definir" end)

    confronto =
      case equipes do
        [a, b] -> "#{a} vs #{b}"
        _ -> "Confronto a definir"
      end

    campeonato = get_in(partida, ["league", "name"]) || "Não informado"
    fase = get_in(partida, ["tournament", "name"]) || "Não informada"
    data = formatar_data(partida["begin_at"])
    mapas = partida["number_of_games"] || "?"

    "**#{confronto}**\n #{campeonato} — #{fase}\n #{data}\n MD#{mapas}"
  end

  def futebol(competicao) do
    case Api.classificacao_futebol(competicao) do
      {:ok, dados} when is_map(dados) ->
        classificacao =
          Enum.find(dados["standings"] || [], fn item -> item["type"] == "TOTAL" end)

        tabela = (classificacao || %{})["table"] || []

        if tabela != [] do
          tabela
          |> Enum.map(fn time ->
            "#{time["position"]}. #{time["team"]["name"]} — #{time["points"]} pts | #{time["won"]}V #{time["draw"]}E #{time["lost"]}D"
          end)
          |> Enum.join("\n")
        else
          "Classificação não disponível."
        end

      _ ->
        "Não foi possível consultar a classificação."
    end
  end

  def jogos_basquete(liga, dia) do
    hoje =
      DateTime.utc_now()
      |> DateTime.add(-3, :hour)
      |> DateTime.to_date()

    data =
      case dia do
        "hoje" -> hoje
        "ontem" -> Date.add(hoje, -1)
        "amanha" -> Date.add(hoje, 1)
      end

    case Api.jogos_basquete(liga, Date.to_iso8601(data)) do
      {:ok, []} ->
        "Nenhum jogo encontrado."

      {:ok, jogos} when is_list(jogos) ->
        jogos
        |> Enum.map(&formatar_jogo_basquete/1)
        |> Enum.join("\n\n")

      _ ->
        "Não foi possível consultar os jogos de basquete."
    end
  end

  defp formatar_jogo_basquete(jogo) do
    casa = jogo["home_team"]["name"]
    visitante = jogo["away_team"]["name"]

    resultado =
      if jogo["status"] == "final" do
        "#{jogo["away_score"]} x #{jogo["home_score"]}"
      else
        "#{formatar_data(jogo["start_time"], "%H:%M")}"
      end

    "**#{visitante} vs #{casa}**\n#{resultado}"
  end

  def proximo_futebol(nome) do
    with {:ok, clube} <- Api.buscar_clube(nome),
         {:ok, jogo} <- Api.proximo_jogo_futebol(clube) do
      horario = formatar_data(jogo["date"])
      campeonato = get_in(jogo, ["season", "displayName"]) || "Não informado"

      "**#{jogo["name"]}**\n #{campeonato}\n #{horario}"
    else
      {:error, :nao_encontrado} ->
        "Clube não encontrado nas competições disponíveis."

      {:error, :sem_jogos} ->
        "Nenhuma partida futura encontrada."

      _ ->
        "Não foi possível consultar a próxima partida."
    end
  end

  def favorito_adicionar(usuario, clube) do
    Store.adicionar(usuario, clube)
    "#{clube} adicionado aos favoritos."
  end

  def favorito_listar(usuario) do
    case Store.listar(usuario) do
      [] -> "Você não possui clubes favoritos."
      clubes -> "**Seus favoritos:**\n" <> Enum.join(clubes, "\n")
    end
  end

  def favorito_remover(usuario, clube) do
    Store.remover(usuario, clube)
    "#{clube} removido dos favoritos."
  end

  defp formatar_data(texto, formato \\ "%d/%m/%Y às %H:%M") do
    case Api.data_hora(texto) do
      nil -> "Horário não informado"
      data -> data |> DateTime.add(-3, :hour) |> Calendar.strftime(formato)
    end
  end
end
