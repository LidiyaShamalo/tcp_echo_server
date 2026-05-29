defmodule TCPEchoServer.IntegrationTest do
  use ExUnit.Case, async: true

  test "send back the received data" do
    {:ok, socket} =
      :gen_tcp.connect(~c"localhost", 4000, [:binary, active: false])

    assert :ok = :gen_tcp.send(socket, "Hello world!\n")

    assert {:ok, data} = :gen_tcp.recv(socket, 0, 500)
    assert data == "Hello world!\n"
  end

  test "handles fragmented data" do
    {:ok, socket} =
      :gen_tcp.connect(~c"localhost", 4000, [:binary, active: false])

    assert :ok = :gen_tcp.send(socket, "Hello")
    assert :ok = :gen_tcp.send(socket, " world!\nand one more\n")

    expected = "Hello world!\nand one more\n"

    assert {:ok, data} = recv_until(socket, expected, <<>>)
    assert data == expected
  end

  test "handles multiple clients simultaneously" do
    tasks =
      for _ <- 1..5 do
        Task.async(fn ->
          {:ok, socket} =
            :gen_tcp.connect(~c"localhost", 4000, [:binary, active: false])

          assert :ok = :gen_tcp.send(socket, "Hello world!\n")

          assert {:ok, data} = :gen_tcp.recv(socket, 0, 500)
          assert data == "Hello world!\n"
        end)
      end

    Task.await_many(tasks)
  end




  defp recv_until(_socket, expected, buffer)
    when byte_size(buffer) >= byte_size(expected)
  do
      {:ok, buffer}
  end

  defp recv_until(socket, expected, buffer) do
    case :gen_tcp.recv(socket, 0, 500) do
      {:ok, chunk} ->
        recv_until(socket, expected, buffer <> chunk)

      {:error, reason} ->
        {:error, reason}
    end
  end
end
