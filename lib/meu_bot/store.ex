defmodule MeuBot.Store do
  use GenServer

  @arquivo "favoritos.json"

  def start_link(_) do
    GenServer.start_link(__MODULE__, %{}, name: __MODULE__)
  end

  @impl true
  def init(_) do
    case File.read(@arquivo) do
      {:ok, conteudo} ->
        case Jason.decode(conteudo) do
          {:ok, dados} when is_map(dados) -> {:ok, dados}
          _ -> {:stop, :json_invalido}
        end

      {:error, :enoent} ->
        {:ok, %{}}

      {:error, motivo} ->
        {:stop, motivo}
    end
  end

  def adicionar(usuario, clube) do
    GenServer.call(__MODULE__, {:adicionar, to_string(usuario), clube})
  end

  def listar(usuario) do
    GenServer.call(__MODULE__, {:listar, to_string(usuario)})
  end

  def remover(usuario, clube) do
    GenServer.call(__MODULE__, {:remover, to_string(usuario), clube})
  end

  @impl true
  def handle_call({:adicionar, usuario, clube}, _from, dados) do
    favoritos = Map.get(dados, usuario, [])

    novos = Enum.uniq(favoritos ++ [clube])
    novos_dados = Map.put(dados, usuario, novos)
    salvar(novos_dados)

    {:reply, :ok, novos_dados}
  end

  def handle_call({:listar, usuario}, _from, dados) do
    {:reply, Map.get(dados, usuario, []), dados}
  end

  def handle_call({:remover, usuario, clube}, _from, dados) do
    favoritos = Map.get(dados, usuario, [])
    novos_dados = Map.put(dados, usuario, List.delete(favoritos, clube))
    salvar(novos_dados)

    {:reply, :ok, novos_dados}
  end

  defp salvar(dados) do
    File.write!(@arquivo, Jason.encode!(dados))
  end
end
