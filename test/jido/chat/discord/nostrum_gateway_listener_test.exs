defmodule Jido.Chat.Discord.NostrumGatewayListenerTest do
  use ExUnit.Case, async: false

  alias Jido.Chat
  alias Jido.Chat.{Author, ReplyContext}
  alias Jido.Chat.Discord.{Adapter, NostrumGatewayBuffer, NostrumGatewayListener}

  defmodule PayloadStruct do
    defstruct [:id, :nested]
  end

  test "listener joins consumer group and forwards supported events into bridge buffer" do
    bridge_id = "bridge_listener_forward"
    test_pid = self()

    start_supervised!({NostrumGatewayBuffer, bridge_id: bridge_id})

    join_fun = fn pid ->
      send(test_pid, {:joined_consumer_group, pid})
      :ok
    end

    listener_pid =
      start_supervised!({NostrumGatewayListener, bridge_id: bridge_id, join_fun: join_fun})

    assert_receive {:joined_consumer_group, ^listener_pid}, 200

    send(
      listener_pid,
      {:event, {:MESSAGE_CREATE, %PayloadStruct{id: "msg-1", nested: %PayloadStruct{id: "n1"}}, %{}}}
    )

    assert [{"MESSAGE_CREATE", payload}] = await_buffer_events(bridge_id)
    assert payload.id == "msg-1"
    assert payload.nested.id == "n1"
    refute Map.has_key?(payload, :__struct__)
    refute Map.has_key?(payload.nested, :__struct__)

    send(listener_pid, {:event, {:MESSAGE_UPDATE, %{id: "msg-1", channel_id: "channel-1"}, %{}}})
    assert [{"MESSAGE_UPDATE", %{id: "msg-1", channel_id: "channel-1"}}] = await_buffer_events(bridge_id)

    updated_message = %{id: "msg-2", channel_id: "channel-1", content: "new content"}

    send(listener_pid, {:event, {:MESSAGE_UPDATE, {%{id: "msg-1"}, updated_message}, %{}}})

    assert [{"MESSAGE_UPDATE", ^updated_message}] = await_buffer_events(bridge_id)

    send(listener_pid, {:event, {:MESSAGE_DELETE, %{id: "msg-1", channel_id: "channel-1"}, %{}}})
    assert [{"MESSAGE_DELETE", %{id: "msg-1", channel_id: "channel-1"}}] = await_buffer_events(bridge_id)
  end

  test "normalizes a Nostrum gateway reply after decoding and buffering" do
    bridge_id = "bridge_listener_reply"
    chat = Chat.new(user_name: "jido", adapters: %{discord: Adapter})
    start_supervised!({NostrumGatewayBuffer, bridge_id: bridge_id})

    listener =
      start_supervised!({NostrumGatewayListener, bridge_id: bridge_id, join_fun: fn _pid -> :ok end})

    payload = %{
      "id" => "112",
      "channel_id" => "222",
      "guild_id" => "333",
      "type" => 19,
      "content" => "Yes",
      "message_reference" => %{"type" => 0, "message_id" => "111", "channel_id" => "222"},
      "referenced_message" => %{
        "id" => "111",
        "channel_id" => "222",
        "content" => "Continue?",
        "author" => %{"id" => "555", "bot" => true}
      }
    }

    send(listener, {:event, {:MESSAGE_CREATE, Nostrum.Struct.Message.to_struct(payload), %{}}})
    assert [event] = await_buffer_events(bridge_id)
    assert {:ok, _chat, incoming} = Adapter.handle_gateway_event(chat, event)
    assert incoming.external_reply_to_id == "111"

    assert %ReplyContext{
             external_message_id: "111",
             text: "Continue?",
             author: %Author{user_id: "555", is_bot: true}
           } = incoming.reply_context

    forwarded =
      payload
      |> Map.merge(%{"id" => "113", "type" => 0, "flags" => 16_384})
      |> put_in(["message_reference", "type"], 1)
      |> Map.delete("referenced_message")
      |> Nostrum.Struct.Message.to_struct()

    send(listener, {:event, {:MESSAGE_CREATE, forwarded, %{}}})
    assert [event] = await_buffer_events(bridge_id)
    assert {:ok, _chat, incoming} = Adapter.handle_gateway_event(chat, event)
    assert incoming.external_reply_to_id == nil
    assert incoming.reply_context == nil
  end

  test "listener ignores unsupported event names" do
    bridge_id = "bridge_listener_ignore"

    start_supervised!({NostrumGatewayBuffer, bridge_id: bridge_id})

    start_supervised!({NostrumGatewayListener, bridge_id: bridge_id, join_fun: fn _pid -> :ok end})

    listener_pid = NostrumGatewayListener.whereis(bridge_id)
    send(listener_pid, {:event, {:GUILD_CREATE, %{id: "guild-1"}, %{}}})

    assert [] == NostrumGatewayBuffer.pop_events(bridge_id)
  end

  test "buffer enforces max_events limit" do
    bridge_id = "bridge_listener_limit"
    start_supervised!({NostrumGatewayBuffer, bridge_id: bridge_id, max_events: 2})

    :ok = NostrumGatewayBuffer.push_event(bridge_id, {"MESSAGE_CREATE", %{id: "1"}})
    :ok = NostrumGatewayBuffer.push_event(bridge_id, {"MESSAGE_CREATE", %{id: "2"}})
    :ok = NostrumGatewayBuffer.push_event(bridge_id, {"MESSAGE_CREATE", %{id: "3"}})

    assert [
             {"MESSAGE_CREATE", %{id: "2"}},
             {"MESSAGE_CREATE", %{id: "3"}}
           ] = NostrumGatewayBuffer.pop_events(bridge_id, 10)
  end

  defp await_buffer_events(bridge_id, timeout_ms \\ 300) do
    deadline = System.monotonic_time(:millisecond) + timeout_ms
    do_await_buffer_events(bridge_id, deadline)
  end

  defp do_await_buffer_events(bridge_id, deadline) do
    case NostrumGatewayBuffer.pop_events(bridge_id, 10) do
      [] ->
        if System.monotonic_time(:millisecond) < deadline do
          Process.sleep(10)
          do_await_buffer_events(bridge_id, deadline)
        else
          []
        end

      events ->
        events
    end
  end
end
