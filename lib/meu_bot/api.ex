defmodule MeuBot.Api do
  def proximas_partidas_cs2 do
    token = System.get_env("PANDASCORE_TOKEN")

    if token in [nil, ""] do
      {:error, :token_ausente}
    else
      url = "https://api.pandascore.co/csgo/matches/upcoming?per_page=15"
      get_json(url, [{"Authorization", "Bearer #{token}"}])
    end
  end

  def classificacao_futebol(competicao) do
    token = System.get_env("FOOTBALL_DATA_TOKEN")

    if token in [nil, ""] do
      {:error, :token_ausente}
    else
      url = "https://api.football-data.org/v4/competitions/#{competicao}/standings"
      get_json(url, [{"X-Auth-Token", token}])
    end
  end

  def jogos_basquete(liga, data) do
    token = System.get_env("API_NINJAS_KEY")

    if token in [nil, ""] do
      {:error, :token_ausente}
    else
      url = "https://api.api-ninjas.com/v1/basketballgames?league=#{liga}&date=#{data}"
      get_json(url, [{"X-Api-Key", token}])
    end
  end

  def buscar_clube(nome) do
    parametros =
      URI.encode_query(%{
        "action" => "wbsearchentities",
        "search" => nome,
        "language" => "en",
        "format" => "json",
        "limit" => "10"
      })

    url = "https://www.wikidata.org/w/api.php?#{parametros}"

    with {:ok, dados} <- get_json(url, [{"User-Agent", "SportsHubAcademic/1.0"}]) do
      clube =
        Enum.find(dados["search"] || [], fn item ->
          descricao = String.downcase(item["description"] || "")

          String.contains?(descricao, "football club") or
            String.contains?(descricao, "soccer club")
        end)

      if clube do
        {:ok, clube["label"]}
      else
        {:error, :nao_encontrado}
      end
    end
  end

  def proximo_jogo_futebol(nome) do
    ligas = ["eng.1", "fra.1", "esp.1", "ger.1", "ita.1", "bra.1"]

    resultado =
      Enum.find_value(ligas, fn liga ->
        url = "https://site.api.espn.com/apis/site/v2/sports/soccer/#{liga}/teams"

        case get_json(url) do
          {:ok, dados} ->
            equipes =
              get_in(dados, ["sports", Access.at(0), "leagues", Access.at(0), "teams"]) || []

            equipe =
              Enum.find(equipes, fn item ->
                normalizar_nome(item["team"]["displayName"]) == normalizar_nome(nome)
              end)

            if equipe do
              buscar_calendario(equipe["team"]["id"], liga)
            end

          {:error, _} ->
            nil
        end
      end)

    resultado || {:error, :nao_encontrado}
  end

  defp buscar_calendario(id, liga) do
    url =
      "https://site.api.espn.com/apis/site/v2/sports/soccer/#{liga}/teams/#{id}/schedule?fixture=true"

    with {:ok, dados} <- get_json(url) do
      proximo =
        (dados["events"] || [])
        |> Enum.filter(fn jogo -> futura?(jogo["date"]) end)
        |> Enum.sort_by(fn jogo -> data_hora(jogo["date"]) end, DateTime)
        |> List.first()

      if proximo do
        {:ok, proximo}
      else
        {:error, :sem_jogos}
      end
    end
  end

  defp normalizar_nome(nome) do
    nome
    |> String.downcase()
    |> String.replace(~r/[^[:alnum:]\s]/u, " ")
    |> String.split()
    |> Enum.reject(fn palavra ->
      palavra in ["fc", "cf", "sc", "ac", "ec", "osc", "as", "se", "cr"]
    end)
    |> Enum.join(" ")
    |> String.replace_prefix("clube de regatas do ", "")
    |> String.replace_prefix("sociedade esportiva ", "")
    |> String.replace_prefix("associazione sportiva ", "")
  end

  def data_hora(texto) do
    texto = Regex.replace(~r/T(\d{2}:\d{2})Z$/, texto || "", "T\\1:00Z")

    case DateTime.from_iso8601(texto) do
      {:ok, data, _} -> data
      _ -> nil
    end
  end

  def futura?(texto) do
    case data_hora(texto) do
      nil -> false
      data -> DateTime.compare(data, DateTime.utc_now()) == :gt
    end
  end

  defp get_json(url, headers \\ []) do
    case HTTPoison.get(url, headers, timeout: 10_000, recv_timeout: 10_000) do
      {:ok, %{status_code: 200, body: body}} -> Jason.decode(body)
      {:ok, %{status_code: status}} -> {:error, status}
      {:error, motivo} -> {:error, motivo}
    end
  end
end
