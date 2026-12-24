# Plumbline requires Elixir 1.20. Older test lanes do not load it, so there the
# contracts report one skipped test and run only where Plumbline is available.
unless Code.ensure_loaded?(Plumbline.APICase) do
  defmodule Plumbline.APICase do
    @moduledoc false
    defmacro __using__(opts) do
      quote do
        use ExUnit.Case, unquote(opts)
        import Plumbline.APICase
        @moduletag skip: "Plumbline requires Elixir 1.20"
        test "public API contract", do: :ok
      end
    end

    defmacro public_api(_module, _block), do: nil
    defmacro internal(_module), do: nil
  end
end

defmodule Jido.Chat.Discord.PublicAPITest do
  use Plumbline.APICase, async: true

  public_api Jido.Chat.Discord do
    @spec actions() :: [module()]
    @spec adapter() :: module()
    @spec catalog() :: Jido.Signal.Catalog.t()
    @spec event_definitions() :: [module()]
    @spec operations() :: [{module(), module()}]
    @spec signal_definitions() :: [module()]
  end

  public_api Jido.Chat.Discord.Adapter do
  end

  public_api Jido.Chat.Discord.Interaction do
    @struct bot_id: :required,
            client_id: :required,
            interaction_id: :required,
            received_at: :required,
            room_id: :required,
            token: :required
    @type t() :: %Jido.Chat.Discord.Interaction{
            bot_id: String.t(),
            client_id: String.t(),
            interaction_id: String.t(),
            received_at: integer(),
            room_id: String.t(),
            token: String.t()
          }
  end

  public_api Jido.Chat.Discord.RespondInteraction do
    @function invoke: 3
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @function reply: 2
    @spec authoring_contract() :: map()
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec description() :: String.t() | nil
    @spec name() :: String.t()
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec output_schema() :: Jido.Action.schema()
    @spec reply(Jido.Signal.t(), map(), keyword() | map()) ::
            {:error, term()} | {:ok, Jido.Signal.t()}
    @spec result_schema() :: Jido.Joi.schema()
    @spec run(map(), map()) :: Jido.Action.result()
    @spec schema() :: Jido.Action.schema()
    @spec signal_definition() :: module()
    @spec signal_definitions() :: [module()]
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
    @spec validate_output(Jido.Action.Output.t() | map()) ::
            {:error, Jido.Error.ValidationError.t()} | {:ok, Jido.Action.Output.t() | map()}
    @spec validate_params(term()) :: {:error, term()} | {:ok, map()}
    @spec vsn() :: pos_integer()
  end

  public_api Jido.Chat.Discord.RespondInteraction.Completed do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.RespondInteraction.Failed do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.SendRichMessage do
    @function invoke: 3
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @function reply: 2
    @spec authoring_contract() :: map()
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec description() :: String.t() | nil
    @spec name() :: String.t()
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec output_schema() :: Jido.Action.schema()
    @spec reply(Jido.Signal.t(), map(), keyword() | map()) ::
            {:error, term()} | {:ok, Jido.Signal.t()}
    @spec result_schema() :: Jido.Joi.schema()
    @spec run(map(), map()) :: Jido.Action.result()
    @spec schema() :: Jido.Action.schema()
    @spec signal_definition() :: module()
    @spec signal_definitions() :: [module()]
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
    @spec validate_output(Jido.Action.Output.t() | map()) ::
            {:error, Jido.Error.ValidationError.t()} | {:ok, Jido.Action.Output.t() | map()}
    @spec validate_params(term()) :: {:error, term()} | {:ok, map()}
    @spec vsn() :: pos_integer()
  end

  public_api Jido.Chat.Discord.SendRichMessage.Completed do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.SendRichMessage.Failed do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.Signal.RespondInteraction do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.Signal.SendRichMessage do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.Signal.StartMessageThread do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.Source do
  end

  public_api Jido.Chat.Discord.StartMessageThread do
    @function invoke: 3
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @function reply: 2
    @spec authoring_contract() :: map()
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec description() :: String.t() | nil
    @spec name() :: String.t()
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec output_schema() :: Jido.Action.schema()
    @spec reply(Jido.Signal.t(), map(), keyword() | map()) ::
            {:error, term()} | {:ok, Jido.Signal.t()}
    @spec result_schema() :: Jido.Joi.schema()
    @spec run(map(), map()) :: Jido.Action.result()
    @spec schema() :: Jido.Action.schema()
    @spec signal_definition() :: module()
    @spec signal_definitions() :: [module()]
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
    @spec validate_output(Jido.Action.Output.t() | map()) ::
            {:error, Jido.Error.ValidationError.t()} | {:ok, Jido.Action.Output.t() | map()}
    @spec validate_params(term()) :: {:error, term()} | {:ok, map()}
    @spec vsn() :: pos_integer()
  end

  public_api Jido.Chat.Discord.StartMessageThread.Completed do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.StartMessageThread.Failed do
    @function new!: 0
    @function new!: 1
    @function new: 0
    @function new: 1
    @spec datacontenttype() :: String.t() | nil
    @spec dataschema() :: String.t() | nil
    @spec default_source() :: String.t() | nil
    @spec new!(term(), keyword() | map()) :: Jido.Signal.t() | no_return()
    @spec new(term(), keyword() | map()) ::
            {:error, String.t() | [Jido.Joi.error()]} | {:ok, Jido.Signal.t()}
    @spec schema() :: Jido.Joi.schema()
    @spec type() :: String.t()
    @spec validate_data(term()) :: Jido.Joi.result()
  end

  public_api Jido.Chat.Discord.Transport do
    @callback call(
                String.t(),
                atom(),
                String.t(),
                map() | nil | {:multipart, map(), binary(), String.t()},
                keyword()
              ) :: {:error, term()} | {:ok, term()}
  end

  public_api Jido.Chat.Discord.Transport.REST do
  end

  public_api Jido.Chat.Discord.Webhook do
    @spec verify(Jido.Chat.Client.t(), binary(), list() | map()) ::
            :ok | {:error, :invalid_signature | :missing_public_key}
  end

  internal(Jido.Chat.Discord.Gateway)
  internal(Jido.Chat.Discord.GatewayWorker)
  internal(Jido.Chat.Discord.Normalizer)
  internal(Jido.Chat.Discord.Operations)
end
