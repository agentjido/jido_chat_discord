defmodule Jido.Chat.Discord.AdapterSurfaceTest do
  use ExUnit.Case, async: true

  alias Jido.Chat
  alias Jido.Chat.{Author, ReplyContext}
  alias Jido.Chat.Discord.Adapter
  alias Jido.Chat.FileUpload
  alias Jido.Chat.Media

  setup_all do
    Code.ensure_loaded!(Adapter)
    :ok
  end

  defmodule MockTransport do
    @behaviour Jido.Chat.Discord.Transport

    @impl true
    def send_message(channel_id, text, opts) do
      send(self(), {:send_message, channel_id, text, opts})

      attachment =
        case Keyword.get(opts, :file) do
          nil ->
            []

          file ->
            [
              %{
                id: 99,
                filename: attachment_name(file),
                size: attachment_size(file),
                url: "https://cdn.discordapp.com/mock/#{attachment_name(file)}",
                content_type: attachment_content_type(file)
              }
            ]
        end

      {:ok,
       %{
         message_id: 42,
         channel_id: channel_id,
         timestamp: ~U[2024-01-31 12:00:00.000000Z],
         attachments: attachment
       }}
    end

    @impl true
    def edit_message(channel_id, message_id, text, _opts) do
      send(self(), {:edit_message, channel_id, message_id, text})

      {:ok,
       %{
         message_id: message_id,
         channel_id: channel_id,
         timestamp: ~U[2024-01-31 12:01:00.000000Z]
       }}
    end

    @impl true
    def delete_message(channel_id, message_id, _opts) do
      send(self(), {:delete_message, channel_id, message_id})
      {:ok, true}
    end

    @impl true
    def start_typing(channel_id, opts) do
      send(self(), {:start_typing, channel_id, opts})
      {:ok, true}
    end

    @impl true
    def fetch_metadata(channel_id, _opts) do
      send(self(), {:fetch_metadata, channel_id})
      {:ok, %{id: channel_id, name: "general", type: 0, member_count: 10}}
    end

    @impl true
    def open_dm(user_id, _opts) do
      send(self(), {:open_dm, user_id})
      {:ok, "dm-#{user_id}"}
    end

    @impl true
    def open_thread(channel_id, message_id, opts) do
      send(self(), {:open_thread, channel_id, message_id, opts})
      {:ok, %{id: "thread-#{message_id}", parent_id: channel_id}}
    end

    @impl true
    def add_reaction(channel_id, message_id, emoji, _opts) do
      send(self(), {:add_reaction, channel_id, message_id, emoji})
      {:ok, true}
    end

    @impl true
    def remove_reaction(channel_id, message_id, emoji, _opts) do
      send(self(), {:remove_reaction, channel_id, message_id, emoji})
      {:ok, true}
    end

    @impl true
    def fetch_messages(channel_id, _opts) do
      send(self(), {:fetch_messages, channel_id})

      {:ok,
       %{
         messages: [
           %{
             id: "111",
             channel_id: channel_id,
             content: "history",
             guild_id: nil,
             author: %{id: "444", username: "user", global_name: nil}
           }
         ],
         next_cursor: nil
       }}
    end

    @impl true
    def fetch_channel_messages(channel_id, opts), do: fetch_messages(channel_id, opts)

    @impl true
    def list_threads(channel_id, _opts) do
      send(self(), {:list_threads, channel_id})

      {:ok,
       %{
         threads: [
           %{id: "thread-1", parent_id: channel_id, message_count: 3}
         ],
         next_cursor: nil
       }}
    end

    @impl true
    def fetch_message(channel_id, message_id, _opts) do
      send(self(), {:fetch_message, channel_id, message_id})

      attachments =
        if message_id == "expired-message" do
          [
            %{
              id: "attachment-1",
              filename: "file.png",
              content_type: "image/png",
              url: "https://cdn.discordapp.com/refreshed.png"
            }
          ]
        else
          []
        end

      {:ok,
       %{
         id: message_id,
         channel_id: channel_id,
         content: "single",
         guild_id: nil,
         author: %{id: "444", username: "user", global_name: nil},
         attachments: attachments
       }}
    end

    @impl true
    def download_file("https://cdn.discordapp.com/expired.png", _opts) do
      {:error, {:http_error, 403, "expired"}}
    end

    def download_file("https://cdn.discordapp.com/refreshed.png", _opts) do
      {:ok, "refreshed bytes"}
    end

    def download_file(url, opts) do
      send(self(), {:download_file, url, opts})
      {:ok, "downloaded bytes"}
    end

    @impl true
    def fetch_thread(channel_id, _opts) do
      send(self(), {:fetch_thread, channel_id})
      {:ok, %{id: channel_id, name: "thread-name", type: 11}}
    end

    @impl true
    def create_interaction_response(interaction_id, interaction_token, payload, _opts) do
      send(self(), {:interaction_response, interaction_id, interaction_token, payload})
      {:ok, true}
    end

    defp attachment_name(path) when is_binary(path), do: Path.basename(path)
    defp attachment_name(%{name: name}), do: name

    defp attachment_size(path) when is_binary(path) do
      path |> File.read!() |> byte_size()
    end

    defp attachment_size(%{body: body}), do: byte_size(body)

    defp attachment_content_type(path) when is_binary(path), do: MIME.from_path(path)
    defp attachment_content_type(%{name: name}), do: MIME.from_path(name)
  end

  test "channel metadata" do
    caps = Adapter.capabilities()

    assert Adapter.channel_type() == :discord
    assert caps.send_message == :native
    assert caps.edit_message == :native
    assert caps.delete_message == :native
    assert caps.open_thread == :native
    assert caps.fetch_media == :native
  end

  test "adapter capabilities matrix declares native/fallback/unsupported surfaces" do
    caps = Jido.Chat.Discord.Adapter.capabilities()

    assert caps.send_message == :native
    assert caps.send_file == :native
    assert caps.edit_message == :native
    assert caps.list_threads == :native
    assert caps.stream == :fallback
    assert caps.open_modal == :native

    assert :ok = Jido.Chat.Adapter.validate_capabilities(Jido.Chat.Discord.Adapter)
  end

  test "transform_incoming/1 with atom map" do
    msg = %{
      id: 111,
      channel_id: 222,
      content: "Hello",
      timestamp: ~U[2024-01-31 12:00:00.000000Z],
      guild_id: 333,
      author: %{id: 444, username: "user", global_name: "User"}
    }

    assert {:ok, incoming} = Adapter.transform_incoming(msg)
    assert incoming.external_room_id == "222"
    assert incoming.external_user_id == 444
    assert incoming.text == "Hello"
    assert incoming.external_reply_to_id == nil
    assert incoming.reply_context == nil
    assert incoming.chat_type == :guild
    assert incoming.channel_meta.adapter_name == :discord
    assert incoming.channel_meta.external_room_id == "222"
    assert incoming.channel_meta.is_dm == false
  end

  test "gateway preserves unmentioned bot replies in channels and threads" do
    for {routing, room_id, thread_id, delivery_room_id} <- [
          {%{"channel_id" => "222"}, "222", nil, "222"},
          {%{"channel_id" => "223", "parent_id" => "222"}, "222", "223", "223"}
        ] do
      chat = Chat.new(user_name: "jido", adapters: %{discord: Adapter})

      message =
        Map.merge(routing, %{
          "id" => "112",
          "guild_id" => "333",
          "type" => 19,
          "content" => "Yes",
          "author" => %{"id" => "444"},
          "mentions" => [],
          "message_reference" => %{"type" => 0, "message_id" => "111", "channel_id" => delivery_room_id},
          "referenced_message" => %{
            "id" => 111,
            "channel_id" => delivery_room_id,
            "content" => "Continue?",
            "author" => %{"id" => "555", "username" => "jido", "global_name" => "Jido", "bot" => true}
          }
        })

      assert {:ok, _chat, incoming} = Adapter.handle_gateway_event(chat, {:MESSAGE_CREATE, message})
      refute incoming.was_mentioned
      assert incoming.external_room_id == room_id
      assert incoming.external_thread_id == thread_id
      assert incoming.delivery_external_room_id == delivery_room_id
      assert incoming.external_reply_to_id == "111"

      assert %ReplyContext{
               external_message_id: "111",
               text: "Continue?",
               author: %Author{user_id: "555", user_name: "jido", full_name: "Jido", is_bot: true}
             } = incoming.reply_context
    end
  end

  test "normalizes a human reply target when the reference type is omitted" do
    message = %{
      channel_id: 222,
      type: 19,
      message_reference: %{message_id: 111},
      referenced_message: %{id: "111", author: %{id: 555, username: "jane", bot: false}}
    }

    assert {:ok, incoming} = Adapter.transform_incoming(message)
    assert incoming.external_reply_to_id == 111

    assert %ReplyContext{
             external_message_id: 111,
             text: nil,
             author: %Author{user_id: "555", user_name: "jane", is_bot: false}
           } = incoming.reply_context
  end

  test "keeps the reply target without context for unavailable or inconsistent references" do
    message = %{
      channel_id: 222,
      type: 19,
      message_reference: %{message_id: 111, channel_id: 222}
    }

    unverified_author = %{id: 555, username: "jido", bot: true}

    for fields <- [
          %{},
          %{referenced_message: nil},
          %{referenced_message: %{author: unverified_author}},
          %{referenced_message: %{id: 999, author: unverified_author}},
          %{
            message_reference: %{message_id: 111},
            referenced_message: %{id: 111, channel_id: 999, author: unverified_author}
          }
        ] do
      assert {:ok, incoming} = Adapter.transform_incoming(Map.merge(message, fields))
      assert incoming.external_reply_to_id == 111
      assert incoming.reply_context == nil
    end
  end

  test "keeps matching reply content when the author has no ID" do
    message = %{
      channel_id: 222,
      type: 19,
      message_reference: %{message_id: "111"},
      referenced_message: %{id: 111, content: "Original", author: %{username: "jido"}}
    }

    assert {:ok, incoming} = Adapter.transform_incoming(message)

    assert %ReplyContext{external_message_id: "111", text: "Original", author: nil} =
             incoming.reply_context
  end

  test "ignores references on forwards, crossposts, pins, thread starters and incomplete replies" do
    message = %{
      channel_id: 222,
      referenced_message: %{id: 111, author: %{id: 555, bot: true}}
    }

    for fields <- [
          %{type: 0, message_reference: %{type: 1, message_id: 111}},
          %{type: 19, message_reference: %{type: 1, message_id: 111}},
          %{type: 19, message_reference: %{type: 2, message_id: 111}},
          %{type: 19, flags: 2, message_reference: %{message_id: 111}},
          %{type: 19, flags: 16_384, message_reference: %{message_id: 111}},
          %{type: 19, message_reference: %{message_id: 111, channel_id: 999}},
          %{type: 6, message_reference: %{message_id: 111}},
          %{type: 21, message_reference: %{message_id: 111}},
          %{type: 19},
          %{type: 19, message_reference: %{}}
        ] do
      assert {:ok, incoming} = Adapter.transform_incoming(Map.merge(message, fields))
      assert incoming.external_reply_to_id == nil
      assert incoming.reply_context == nil
    end
  end

  test "transform_incoming/1 with string map" do
    msg = %{
      "id" => 111,
      "channel_id" => 222,
      "content" => "Hello",
      "timestamp" => ~U[2024-01-31 12:00:00.000000Z],
      "guild_id" => nil,
      "author" => %{"id" => 444, "username" => "user", "global_name" => nil}
    }

    assert {:ok, incoming} = Adapter.transform_incoming(msg)
    assert incoming.external_room_id == "222"
    assert incoming.external_user_id == 444
    assert incoming.display_name == "user"
    assert incoming.chat_type == :dm
    assert incoming.channel_meta.adapter_name == :discord
    assert incoming.channel_meta.external_room_id == "222"
    assert incoming.channel_meta.is_dm == true
  end

  test "transform_incoming/1 extracts attachments" do
    msg = %{
      id: 1,
      channel_id: 2,
      content: nil,
      guild_id: 3,
      author: %{id: 4, username: "u", global_name: "U"},
      attachments: [
        %{
          id: 9,
          url: "https://cdn.discordapp.com/file.png",
          filename: "file.png",
          content_type: "image/png",
          size: 256,
          width: 128,
          height: 128
        },
        %{
          id: 10,
          url: "https://cdn.discordapp.com/fallback.png",
          filename: "fallback.png",
          content_type: nil
        },
        %{
          id: 11,
          url: "https://cdn.discordapp.com/archive.unknown",
          filename: "archive.unknown",
          content_type: " "
        },
        %{
          id: 12,
          url: " ",
          proxy_url: "https://cdn.discordapp.com/photo.PNG?token=signed",
          filename: " ",
          content_type: nil
        },
        %{
          id: 13,
          url: "https://cdn.discordapp.com/download/13",
          filename: "misleading.png",
          content_type: " application/pdf; charset=binary "
        }
      ]
    }

    assert {:ok, incoming} = Adapter.transform_incoming(msg)

    assert [media, fallback, unknown, signed_url, misleading] = incoming.media
    assert media.kind == :image
    assert media.url == "https://cdn.discordapp.com/file.png"
    assert media.media_type == "image/png"

    assert media.metadata == %{
             attachment_id: "9",
             channel_id: "2",
             filename: "file.png",
             message_id: "1"
           }

    assert fallback.kind == :image
    assert fallback.filename == "fallback.png"
    assert fallback.media_type == nil

    assert unknown.kind == :file
    assert unknown.filename == "archive.unknown"
    assert unknown.media_type == nil

    assert signed_url.kind == :image
    assert signed_url.url == "https://cdn.discordapp.com/photo.PNG?token=signed"
    assert signed_url.filename == nil
    assert signed_url.media_type == nil

    assert misleading.kind == :file
    assert misleading.media_type == "application/pdf"
  end

  test "fetch_media/2 downloads raw URLs and media references" do
    url = "https://cdn.discordapp.com/file.png"

    assert {:ok, "downloaded bytes"} = Adapter.fetch_media(url, transport: MockTransport)
    assert_received {:download_file, ^url, opts}
    assert opts[:transport] == MockTransport

    media = Media.new(%{url: url, filename: "file.png"})

    assert {:ok, "downloaded bytes"} = Adapter.fetch_media(media, transport: MockTransport)
    assert_received {:download_file, ^url, _opts}
  end

  test "fetch_media/2 refreshes an expired Discord attachment URL" do
    media =
      Media.new(%{
        url: "https://cdn.discordapp.com/expired.png",
        filename: "file.png",
        metadata: %{
          attachment_id: "attachment-1",
          channel_id: "123",
          filename: "file.png",
          message_id: "expired-message"
        }
      })

    assert {:ok, "refreshed bytes"} = Adapter.fetch_media(media, transport: MockTransport)
    assert_received {:fetch_message, "123", "expired-message"}

    filename_fallback = put_in(media.metadata.attachment_id, "stale-attachment-id")

    assert {:ok, "refreshed bytes"} =
             Adapter.fetch_media(filename_fallback, transport: MockTransport)

    assert_received {:fetch_message, "123", "expired-message"}

    assert {:error, {:http_error, 403, "expired"}} =
             Adapter.fetch_media("https://cdn.discordapp.com/expired.png",
               transport: MockTransport
             )

    refute_received {:fetch_message, _, _}
  end

  test "transform_incoming/1 unsupported input" do
    assert {:error, :unsupported_message_type} = Adapter.transform_incoming("invalid")
  end

  test "send_message/3 delegates to transport" do
    assert {:ok, result} = Adapter.send_message("123", "hi", transport: MockTransport)
    assert_received {:send_message, "123", "hi", []}
    assert result.external_message_id == 42
    assert result.message_id == "42"
  end

  test "send_message/3 maps generic reply_to_id to discord message_reference" do
    assert {:ok, _result} =
             Adapter.send_message("123", "hi",
               transport: MockTransport,
               reply_to_id: 777
             )

    assert_received {:send_message, "123", "hi", opts}
    assert Keyword.get(opts, :message_reference) == %{message_id: "777"}
  end

  test "send_file/3 uploads path-backed and in-memory files" do
    path =
      Path.join(
        System.tmp_dir!(),
        "jido-discord-upload-#{System.unique_integer([:positive])}.txt"
      )

    File.write!(path, "discord path upload\n")

    on_exit(fn ->
      File.rm(path)
    end)

    assert {:ok, path_result} =
             Adapter.send_file(
               "123",
               %FileUpload{
                 kind: :file,
                 path: path,
                 filename: Path.basename(path)
               },
               transport: MockTransport
             )

    assert path_result.message_id == "42"
    assert path_result.metadata.filename == Path.basename(path)
    assert path_result.metadata.upload_kind == :file
    assert path_result.metadata.delivered_kind == :file
    assert_received {:send_message, "123", nil, path_opts}
    assert Keyword.get(path_opts, :file) == path

    assert {:ok, bytes_result} =
             Adapter.send_file(
               "123",
               %FileUpload{
                 kind: :file,
                 data: "discord bytes upload\n",
                 filename: "bytes.txt"
               },
               transport: MockTransport
             )

    assert bytes_result.message_id == "42"
    assert bytes_result.metadata.filename == "bytes.txt"
    assert_received {:send_message, "123", nil, bytes_opts}
    assert Keyword.get(bytes_opts, :file) == %{body: "discord bytes upload\n", name: "bytes.txt"}
  end

  test "send_file/3 returns explicit validation errors for unsupported or incomplete inputs" do
    assert {:error, :missing_filename} =
             Adapter.send_file(
               "123",
               %FileUpload{kind: :file, data: "discord bytes upload\n"},
               transport: MockTransport
             )

    assert {:error, :unsupported_remote_url} =
             Adapter.send_file(
               "123",
               %FileUpload{
                 kind: :file,
                 url: "https://example.com/file.txt",
                 filename: "file.txt"
               },
               transport: MockTransport
             )

    assert {:error, :missing_file_source} =
             Adapter.send_file(
               "123",
               %FileUpload{kind: :file, filename: "missing.txt"},
               transport: MockTransport
             )
  end

  test "edit_message/4 delegates to transport" do
    assert {:ok, result} = Adapter.edit_message("123", "777", "updated", transport: MockTransport)
    assert_received {:edit_message, "123", "777", "updated"}
    assert result.message_id == "777"
  end

  test "delete/start_typing/fetch_metadata methods work" do
    assert :ok = Adapter.delete_message("123", "777", transport: MockTransport)
    assert_received {:delete_message, "123", "777"}

    assert :ok = Adapter.start_typing("123", transport: MockTransport)
    assert_received {:start_typing, "123", []}

    assert {:ok, info} = Adapter.fetch_metadata("123", transport: MockTransport)
    assert_received {:fetch_metadata, "123"}
    assert info.id == "123"
    assert info.name == "general"
  end

  test "open_dm and ephemeral fallback" do
    assert {:ok, "dm-42"} = Adapter.open_dm("42", transport: MockTransport)
    assert_received {:open_dm, "42"}

    assert {:ok, ephemeral} =
             Adapter.post_ephemeral("123", "42", "secret",
               fallback_to_dm: true,
               transport: MockTransport
             )

    assert ephemeral.used_fallback == true
    assert ephemeral.thread_id == "discord:dm-42"
  end

  test "reaction and history helpers" do
    assert :ok = Adapter.add_reaction("123", "777", "👍", transport: MockTransport)
    assert_received {:add_reaction, "123", "777", "👍"}

    assert :ok = Adapter.remove_reaction("123", "777", "👍", transport: MockTransport)
    assert_received {:remove_reaction, "123", "777", "👍"}

    assert {:ok, page} = Adapter.fetch_messages("123", transport: MockTransport)
    assert_received {:fetch_messages, "123"}
    assert length(page.messages) == 1

    assert {:ok, page2} = Adapter.fetch_channel_messages("123", transport: MockTransport)
    assert_received {:fetch_messages, "123"}
    assert length(page2.messages) == 1

    assert {:ok, threads} = Adapter.list_threads("123", transport: MockTransport)
    assert_received {:list_threads, "123"}
    assert length(threads.threads) == 1
  end

  test "handle_webhook/3 normalizes and routes through Jido.Chat.process_message/5" do
    chat =
      Chat.new(user_name: "jido", adapters: %{discord: Jido.Chat.Discord.Adapter})
      |> Chat.on_new_mention(fn _thread, _incoming -> send(self(), :mention) end)

    payload = %{
      "id" => "111",
      "channel_id" => "222",
      "content" => "@jido ping",
      "timestamp" => ~U[2024-01-31 12:00:00.000000Z],
      "guild_id" => nil,
      "author" => %{"id" => "444", "username" => "user", "global_name" => nil}
    }

    assert {:ok, _updated_chat, %Jido.Chat.Incoming{} = incoming} =
             Adapter.handle_webhook(chat, payload, [])

    assert incoming.external_room_id == "222"
    assert incoming.external_message_id == "111"
    assert_received :mention
  end

  test "interaction webhook routes slash/action/modal events" do
    chat =
      Chat.new(adapters: %{discord: Jido.Chat.Discord.Adapter})
      |> Chat.on_slash_command(fn _event -> send(self(), :slash_hit) end)
      |> Chat.on_action(fn _event -> send(self(), :action_hit) end)
      |> Chat.on_modal_submit(fn _event -> send(self(), :modal_hit) end)

    slash_payload = %{
      "id" => "900",
      "type" => 2,
      "channel_id" => "222",
      "data" => %{"name" => "help", "options" => [%{"value" => "topic"}]},
      "member" => %{"user" => %{"id" => "444", "username" => "user"}}
    }

    assert {:ok, _chat, _incoming} = Adapter.handle_webhook(chat, slash_payload, [])
    assert_received :slash_hit

    action_payload = %{
      "id" => "901",
      "type" => 3,
      "channel_id" => "222",
      "data" => %{"custom_id" => "approve", "values" => ["yes"]},
      "member" => %{"user" => %{"id" => "444", "username" => "user"}}
    }

    assert {:ok, _chat, _incoming} = Adapter.handle_webhook(chat, action_payload, [])
    assert_received :action_hit

    modal_payload = %{
      "id" => "902",
      "type" => 5,
      "channel_id" => "222",
      "data" => %{
        "custom_id" => "feedback",
        "components" => [%{"components" => [%{"custom_id" => "notes", "value" => "great"}]}]
      },
      "member" => %{"user" => %{"id" => "444", "username" => "user"}}
    }

    assert {:ok, _chat, _incoming} = Adapter.handle_webhook(chat, modal_payload, [])
    assert_received :modal_hit
  end

  test "handle_webhook/3 fails closed when signature verification fails" do
    chat = Chat.new(adapters: %{discord: Jido.Chat.Discord.Adapter})

    payload = %{
      "id" => "900",
      "type" => 2,
      "channel_id" => "222",
      "data" => %{"name" => "help"},
      "member" => %{"user" => %{"id" => "444", "username" => "user"}}
    }

    assert {:error, :invalid_signature} =
             Adapter.handle_webhook(chat, payload,
               public_key: String.duplicate("A1", 32),
               headers: %{
                 "x-signature-ed25519" => String.duplicate("00", 64),
                 "x-signature-timestamp" => "1706745600"
               },
               raw_body: Jason.encode!(payload)
             )
  end

  test "gateway helper routes reactions and modal_close events" do
    chat =
      Chat.new(adapters: %{discord: Jido.Chat.Discord.Adapter})
      |> Chat.on_reaction(fn _event -> send(self(), :reaction_hit) end)
      |> Chat.on_modal_close(fn _event -> send(self(), :modal_close_hit) end)

    reaction_event = %{
      event: "MESSAGE_REACTION_ADD",
      payload: %{
        channel_id: "222",
        message_id: "111",
        user_id: "444",
        emoji: %{name: "👍"}
      }
    }

    assert {:ok, _chat, _event} = Adapter.handle_gateway_event(chat, reaction_event, [])
    assert_received :reaction_hit

    modal_close_event = %{event: "MODAL_CLOSE", payload: %{id: "abc", custom_id: "feedback"}}
    assert {:ok, _chat, _event} = Adapter.handle_gateway_event(chat, modal_close_event, [])
    assert_received :modal_close_hit
  end

  test "gateway helper routes message lifecycle events without changing message create" do
    chat =
      Chat.new(adapters: %{discord: Jido.Chat.Discord.Adapter})
      |> Chat.on_message_updated(fn event -> send(self(), {:message_updated, event}) end)
      |> Chat.on_message_deleted(fn event -> send(self(), {:message_deleted, event}) end)

    update_payload = %{
      "id" => "111",
      "channel_id" => "222",
      "edited_timestamp" => "2026-08-20T12:00:00Z",
      "flags" => 4
    }

    assert {:ok, chat, %Jido.Chat.EventEnvelope{} = update_envelope} =
             Adapter.handle_gateway_event(chat, %{"t" => "MESSAGE_UPDATE", "d" => update_payload}, [])

    assert update_envelope.event_type == :message_updated
    assert update_envelope.raw == update_payload
    assert update_envelope.payload.message == nil
    assert update_envelope.payload.raw == update_payload
    assert_received {:message_updated, %Jido.Chat.MessageUpdatedEvent{} = updated}
    assert updated.message_id == "111"
    assert updated.message == nil

    delete_payload = %{"id" => "111", "channel_id" => "222", "guild_id" => "guild-1"}

    assert {:ok, chat, %Jido.Chat.EventEnvelope{} = delete_envelope} =
             Adapter.handle_gateway_event(chat, {:MESSAGE_DELETE, delete_payload}, [])

    assert delete_envelope.event_type == :message_deleted
    assert delete_envelope.raw == delete_payload
    assert delete_envelope.payload.author == nil
    assert delete_envelope.payload.message == nil
    assert_received {:message_deleted, %Jido.Chat.MessageDeletedEvent{} = deleted}
    assert deleted.message_id == "111"

    create_payload = %{
      "id" => "112",
      "channel_id" => "222",
      "content" => "new message",
      "author" => %{"id" => "444", "username" => "user"}
    }

    assert {:ok, _chat, %Jido.Chat.Incoming{} = incoming} =
             Adapter.handle_gateway_event(chat, {:MESSAGE_CREATE, create_payload}, [])

    assert incoming.text == "new message"
    assert incoming.external_message_id == "112"

    assert {:error, {:invalid_message_lifecycle_payload, [:channel_id]}} =
             Adapter.handle_gateway_event(chat, {:MESSAGE_UPDATE, %{"id" => "111"}}, [])

    assert {:error, {:invalid_message_lifecycle_payload, [:message_id]}} =
             Adapter.handle_gateway_event(chat, {:MESSAGE_DELETE, %{"channel_id" => "222"}}, [])
  end

  test "gateway helper rejects invalid lifecycle payloads and still routes the next event" do
    chat = Chat.new(adapters: %{discord: Jido.Chat.Discord.Adapter})

    assert {:error, {:invalid_message_lifecycle_payload, [:payload]}} =
             Adapter.handle_gateway_event(chat, %{"t" => "MESSAGE_UPDATE", "d" => "not-a-map"}, [])

    assert {:error, {:invalid_message_lifecycle_payload, [:channel_id, :message_id]}} =
             Adapter.handle_gateway_event(
               chat,
               %{"t" => "MESSAGE_UPDATE", "d" => %{"id" => %{}, "channel_id" => %{}}},
               []
             )

    assert {:ok, _chat, %Jido.Chat.Incoming{} = incoming} =
             Adapter.handle_gateway_event(
               chat,
               {:MESSAGE_CREATE, %{"id" => "112", "channel_id" => "222", "content" => "still routed"}},
               []
             )

    assert incoming.text == "still routed"
  end

  test "post_ephemeral supports native interaction response path" do
    assert {:ok, ephemeral} =
             Adapter.post_ephemeral("123", "42", "secret",
               transport: MockTransport,
               interaction_id: "777",
               interaction_token: "tok"
             )

    assert ephemeral.used_fallback == false

    assert_received {:interaction_response, "777", "tok", %{type: 4, data: %{content: "secret", flags: 64}}}
  end

  test "open_modal/3 supports interaction context and errors when missing context" do
    assert {:ok, modal} =
             Adapter.open_modal(
               "123",
               %{custom_id: "feedback", title: "Feedback", components: []},
               transport: MockTransport,
               interaction_id: "777",
               interaction_token: "tok"
             )

    assert modal.status == :opened

    assert_received {:interaction_response, "777", "tok",
                     %{
                       type: 9,
                       data: %{custom_id: "feedback", title: "Feedback", components: []}
                     }}

    assert {:error, :missing_interaction_context} =
             Adapter.open_modal("123", %{custom_id: "feedback", title: "Feedback"}, [])
  end

  test "interaction ping parse and format path returns noop and pong body" do
    request =
      Jido.Chat.WebhookRequest.new(%{
        adapter_name: :discord,
        payload: %{"type" => 1}
      })

    assert {:ok, :noop} = Jido.Chat.Discord.Adapter.parse_event(request, [])

    response =
      Jido.Chat.Discord.Adapter.format_webhook_response(
        {:ok, Chat.new(adapters: %{discord: Jido.Chat.Discord.Adapter}), :noop},
        request: request
      )

    assert response.body == %{type: 1}
  end

  test "component action payload falls back to payload.message.id for message_id" do
    chat =
      Chat.new(adapters: %{discord: Jido.Chat.Discord.Adapter})
      |> Chat.on_action(fn event -> send(self(), {:action_message_id, event.message_id}) end)

    action_payload = %{
      "id" => "901",
      "type" => 3,
      "channel_id" => "222",
      "message" => %{"id" => "msg-from-payload"},
      "data" => %{"custom_id" => "approve", "values" => ["yes"]},
      "member" => %{"user" => %{"id" => "444", "username" => "user"}}
    }

    assert {:ok, _chat, _incoming} = Adapter.handle_webhook(chat, action_payload, [])
    assert_received {:action_message_id, "msg-from-payload"}
  end
end
