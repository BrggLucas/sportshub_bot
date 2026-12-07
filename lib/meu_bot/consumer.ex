defmodule MeuBot.Consumer do
  use Nostrum.Consumer

  alias MeuBot.Commands
  alias Nostrum.Api.Message

  def handle_event({:MESSAGE_CREATE, msg, _ws_state}) do
    unless msg.author.bot do
      comando = String.split(msg.content || "")
      resposta = executar_comando(comando, msg.author.id)

      if resposta do
        Message.create(msg.channel_id, resposta)
      end
    end
  end

  defp executar_comando(["!cs2"], _usuario), do: Commands.cs2()

  defp executar_comando(["!classificacao", competicao], _usuario) do
    codigo = String.upcase(competicao)

    if Regex.match?(~r/^[A-Z0-9]{2,5}$/, codigo) do
      Commands.futebol(codigo)
    else
      "Código de competição inválido."
    end
  end

  defp executar_comando(["!jogos", liga, dia], _usuario)
       when liga in ["nba", "wnba"] and dia in ["hoje", "ontem", "amanha"] do
    Commands.jogos_basquete(liga, dia)
  end

  defp executar_comando(["!jogos" | _], _usuario) do
    "Use: !jogos <nba ou wnba> <hoje, ontem ou amanha>"
  end

  defp executar_comando(["!proximo", "futebol" | nome], _usuario) when nome != [] do
    Commands.proximo_futebol(Enum.join(nome, " "))
  end

  defp executar_comando(["!favorito", "listar"], usuario) do
    Commands.favorito_listar(usuario)
  end

  defp executar_comando(["!favorito", "adicionar" | nome], usuario) when nome != [] do
    Commands.favorito_adicionar(usuario, Enum.join(nome, " "))
  end

  defp executar_comando(["!favorito", "remover" | nome], usuario) when nome != [] do
    Commands.favorito_remover(usuario, Enum.join(nome, " "))
  end

  defp executar_comando(_comando, _usuario), do: nil
end
