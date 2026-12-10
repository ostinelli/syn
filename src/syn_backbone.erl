%% ==========================================================================================================
%% Syn - A global Process Registry and Process Group manager.
%%
%% The MIT License (MIT)
%%
%% Copyright (c) 2015-2026 Roberto Ostinelli <roberto@ostinelli.net> and Neato Robotics, Inc.
%%
%% Permission is hereby granted, free of charge, to any person obtaining a copy
%% of this software and associated documentation files (the "Software"), to deal
%% in the Software without restriction, including without limitation the rights
%% to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
%% copies of the Software, and to permit persons to whom the Software is
%% furnished to do so, subject to the following conditions:
%%
%% The above copyright notice and this permission notice shall be included in
%% all copies or substantial portions of the Software.
%%
%% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
%% IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
%% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
%% AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
%% LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
%% OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
%% THE SOFTWARE.
%% ==========================================================================================================
%% @private
-module(syn_backbone).
-behaviour(gen_server).

%% API
-export([start_link/0]).
-export([create_tables_for_scope/1]).
-export([get_table_name/2]).
-export([save_process_name/2, get_process_name/1]).
-export([is_strict_mode/0]).
-export([is_exact_term/1]).
-export([exact_key/1, term_of_exact_key/1]).
-export([node_match/2]).
-export([meta_to_call/1, meta_or_update_of_call/1]).

%% gen_server callbacks
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2, code_change/3]).

- if (?OTP_RELEASE >= 23).
-define(ETS_OPTIMIZATIONS, [{decentralized_counters, true}]).
-else.
-define(ETS_OPTIMIZATIONS, []).
-endif.

%% includes
-include("syn.hrl").

-include_lib("kernel/include/logger.hrl").

%% ===================================================================
%% API
%% ===================================================================
-spec start_link() -> {ok, pid()} | {error, term()}.
start_link() ->
    Options = [],
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], Options).

-spec create_tables_for_scope(Scope :: atom()) -> ok.
create_tables_for_scope(Scope) ->
    gen_server:call(?MODULE, {create_tables_for_scope, Scope}).

-spec save_process_name(Key :: term(), ProcessName :: atom()) -> true.
save_process_name(Key, ProcessName) ->
    true = ets:insert(syn_process_names, {Key, ProcessName}).

-spec get_process_name(Key :: term()) -> ProcessName :: atom().
get_process_name(Key) ->
    case ets:lookup(syn_process_names, Key) of
        [{_, ProcessName}] -> ProcessName;
        [] -> undefined
    end.

-spec get_table_name(TableId :: atom(), Scope :: atom()) -> TableName :: atom() | undefined.
get_table_name(TableId, Scope) ->
    case ets:lookup(syn_table_names, {TableId, Scope}) of
        [{_, TableName}] -> TableName;
        [] -> undefined
    end.

-spec is_strict_mode() -> boolean().
is_strict_mode() ->
    application:get_env(syn, strict_mode, false).

%% ===================================================================
%% Callbacks
%% ===================================================================

%% ----------------------------------------------------------------------------------------------------------
%% Init
%% ----------------------------------------------------------------------------------------------------------
-spec init([]) ->
    {ok, State :: map()} |
    {ok, State :: map(), Timeout :: non_neg_integer()} |
    ignore |
    {stop, Reason :: term()}.
init([]) ->
    %% create table names table
    ets:new(syn_table_names, [set, public, named_table, {read_concurrency, true}] ++ ?ETS_OPTIMIZATIONS),
    ets:new(syn_process_names, [set, public, named_table, {read_concurrency, true}] ++ ?ETS_OPTIMIZATIONS),
    %% init
    {ok, #{}}.

%% ----------------------------------------------------------------------------------------------------------
%% Call messages
%% ----------------------------------------------------------------------------------------------------------
-spec handle_call(Request :: term(), From :: term(), State :: map()) ->
    {reply, Reply :: term(), State :: map()} |
    {reply, Reply :: term(), State :: map(), Timeout :: non_neg_integer()} |
    {noreply, State :: map()} |
    {noreply, State :: map(), Timeout :: non_neg_integer()} |
    {stop, Reason :: term(), Reply :: term(), State :: map()} |
    {stop, Reason :: term(), State :: map()}.
handle_call({create_tables_for_scope, Scope}, _From, State) ->
    ensure_table_existence(set, syn_registry_by_name, Scope),
    ensure_table_existence(ordered_set, syn_registry_by_pid, Scope),
    ensure_table_existence(ordered_set, syn_pg_by_name, Scope),
    ensure_table_existence(ordered_set, syn_pg_by_pid, Scope),
    ?LOG_NOTICE(#{event => tables_created, scope => Scope}),
    {reply, ok, State};

handle_call(Request, From, State) ->
    ?LOG_WARNING(#{event => unknown_call, from => From, msg => Request}),
    {reply, undefined, State}.

%% ----------------------------------------------------------------------------------------------------------
%% Cast messages
%% ----------------------------------------------------------------------------------------------------------
-spec handle_cast(Msg :: term(), State :: map()) ->
    {noreply, State :: map()} |
    {noreply, State :: map(), Timeout :: non_neg_integer()} |
    {stop, Reason :: term(), State :: map()}.
handle_cast(Msg, State) ->
    ?LOG_WARNING(#{event => unknown_cast, msg => Msg}),
    {noreply, State}.

%% ----------------------------------------------------------------------------------------------------------
%% All non Call / Cast messages
%% ----------------------------------------------------------------------------------------------------------
-spec handle_info(Info :: term(), State :: map()) ->
    {noreply, State :: map()} |
    {noreply, State :: map(), Timeout :: non_neg_integer()} |
    {stop, Reason :: term(), State :: map()}.
handle_info(Info, State) ->
    ?LOG_WARNING(#{event => unknown_info, msg => Info}),
    {noreply, State}.

%% ----------------------------------------------------------------------------------------------------------
%% Terminate
%% ----------------------------------------------------------------------------------------------------------
-spec terminate(Reason :: term(), State :: map()) -> terminated.
terminate(Reason, _State) ->
    ?LOG_NOTICE(#{event => terminate, reason => Reason}),
    %% return
    terminated.

%% ----------------------------------------------------------------------------------------------------------
%% Convert process state when code is changed.
%% ----------------------------------------------------------------------------------------------------------
-spec code_change(OldVsn :: term(), State :: map(), Extra :: term()) -> {ok, State :: map()}.
code_change(_OldVsn, State, _Extra) ->
    {ok, State}.

%% ===================================================================
%% Internal
%% ===================================================================
%% true when a match pattern and the == of an ordered_set key both compare the term as =:= does: it holds no atom
%% that a match pattern reads as a wildcard or a variable ('_', '$1'), no map, which a pattern matches by subset,
%% no float, which == takes for the integer of the same value, and no fun, whose environment can hold any of these.
%% An atom starts with $ when it sorts from '$' up to '%', the character that follows.
-spec is_exact_term(term()) -> boolean().
is_exact_term(Term) when is_integer(Term); is_bitstring(Term); is_pid(Term) -> true;
is_exact_term(Term) when is_atom(Term) -> Term =/= '_' andalso (Term < '$' orelse Term >= '%');
is_exact_term(Term) when is_tuple(Term) -> is_exact_tuple(Term, tuple_size(Term));
is_exact_term([Head | Tail]) when is_integer(Head) -> is_exact_term(Tail);
is_exact_term([Head | Tail]) -> is_exact_term(Head) andalso is_exact_term(Tail);
is_exact_term([]) -> true;
is_exact_term(Term) when is_reference(Term); is_port(Term) -> true;
is_exact_term(_) -> false.

%% What a match spec takes to select the entries of a node: the node for the head, and the guards to add.
%% A node that the head would read as a pattern is compared in a guard, on the variable given for the head.
-spec node_match(Node :: node(), Variable :: atom()) -> {NodeParam :: term(), Guards :: [tuple()]}.
node_match(Node, Variable) ->
    case is_exact_term(Node) of
        true -> {Node, []};
        false -> {Variable, [{'=:=', Variable, {const, Node}}]}
    end.

%% ----------------------------------------------------------------------------------------------------------
%% Metadata in register and join calls
%% ----------------------------------------------------------------------------------------------------------
%% register/4 and update_registry/3 send the same call to the Scope process, and so do join/4 and update_member/4.
%% In that call, a function means "update the metadata with this function". So that a function can still be stored
%% as metadata, register/4 and join/4 wrap it in a tuple tagged '$syn_meta'. They also wrap metadata that already is
%% such a tuple, so that it isn't unwrapped by mistake. Any other metadata is sent as before.
%%
%% A node running an earlier version of Syn stores a wrapped function as the tuple itself. Before this change, it
%% called the function instead of storing it.
-spec meta_to_call(Meta :: term()) -> CallMeta :: term().
meta_to_call(Meta) when is_function(Meta) -> {'$syn_meta', Meta};
meta_to_call({'$syn_meta', _} = Meta) -> {'$syn_meta', Meta};
meta_to_call(Meta) -> Meta.

-spec meta_or_update_of_call(CallMeta :: term()) -> {meta, Meta :: term()} | {update, Fun :: function()}.
meta_or_update_of_call(Fun) when is_function(Fun) -> {update, Fun};
meta_or_update_of_call({'$syn_meta', Meta}) -> {meta, Meta};
meta_or_update_of_call(Meta) -> {meta, Meta}.

-spec is_exact_tuple(tuple(), non_neg_integer()) -> boolean().
is_exact_tuple(_Tuple, 0) -> true;
is_exact_tuple(Tuple, Index) ->
    is_exact_term(element(Index, Tuple)) andalso is_exact_tuple(Tuple, Index - 1).

%% ----------------------------------------------------------------------------------------------------------
%% Exact keys
%% ----------------------------------------------------------------------------------------------------------
%% The process groups tables have the group name in their keys, {GroupName, Pid} and {Pid, GroupName}, and the
%% registry table by pid has the registry name in its key, {Pid, Name}. These tables are ordered_set, and the
%% process groups ones are read with match specs that have the name in their head. Both read some names as
%% something else:
%%
%%   * An ordered_set compares keys with ==, to which a float and the integer of the same value are one key:
%%     {1, Pid} and {1.0, Pid} can't both be in the table.
%%   * A match spec head reads '_' as anything, an atom such as '$1' as a variable, and a map as any map that has
%%     these keys: the head {'_', Pid} matches every group, and #{a => 1} matches the group #{a => 1, b => 2}.
%%
%% Two names are the same only when they match (=:=). A name that holds none of the above is its own key, which is
%% the case of almost every name: an atom, an integer, a binary, a string, a pid, and the tuples and lists of these.
%% is_exact_term/1 tells these names from the others.
%%
%% Any other name goes in the key as {0.5, EscapedName}. In the escaped name the parts that get misread are
%% replaced, each with a tuple that starts with 0.5, and the rest of the name is as it was:
%%
%%   a float                         1.0         {0.5, f, <<1.0/float>>}
%%   '_', or an atom starting with $ '$1'        {0.5, a, <<"$1">>}
%%   a map                           #{a => 1}   {0.5, m, [{a, 1}]}       the escaped pairs, sorted
%%   a fun                           Fun         {0.5, u, Fun, EscapedEnvironment}
%%
%% For example:
%%
%%   name             key
%%   {room, 42}       {room, 42}
%%   1                1
%%   1.0              {0.5, {0.5, f, <<1.0/float>>}}
%%   '_'              {0.5, {0.5, a, <<"_">>}}
%%   {'$1', b}        {0.5, {{0.5, a, <<"$1">>}, b}}
%%   #{id => 7}       {0.5, {0.5, m, [{id, 7}]}}
%%   {room, 2.5}      {0.5, {room, {0.5, f, <<2.5/float>>}}}
%%   {0.5, x}         {0.5, {{0.5, f, <<0.5/float>>}, x}}
%%
%% Why 0.5. What marks an escaped part has to be something that a name that is its own key can't hold, and that
%% the tables and the match specs compare exactly. Such a name holds no float, and no integer equals 0.5.
%%
%% Why every float is escaped, the ones that equal no integer too. With every float of the name replaced, a tuple
%% that starts with 0.5 can only be an escaped part, and a name that holds a 0.5 of its own is told apart from it
%% (see the last example).
%%
%% Why a fun is kept with its environment. The fun itself is in the escaped part, since nothing else can stand for
%% it. But == takes two funs that differ by a 1 and a 1.0 they hold for the same key: their escaped environments,
%% next to them, differ.
%%
%% The pairs of a map are sorted in term order, for two maps that match to get the same key. That order depends
%% on the name of the node for the references of the node next to the ones of another node: a map that has both
%% among its keys gets another key once the node takes another name, when distribution starts after the name went
%% in the table.
%%
%% The tables themselves keep their keys in term order, which depends on the name of the node in the same way: a
%% key that holds a reference, a pid or a port of the node next to one of another node can be out of place in its
%% table once the node takes another name, and a read or a write by that key can miss its row.
-spec exact_key(Name :: term()) -> Key :: syn_exact_key().
exact_key(Name) ->
    case is_exact_term(Name) of
        true -> Name;
        false -> {0.5, escape_term(Name)}
    end.

%% the name that exact_key/1 was given
-spec term_of_exact_key(Key :: syn_exact_key()) -> Name :: term().
term_of_exact_key({Float, EscapedName}) when is_float(Float) -> unescape_term(EscapedName);
term_of_exact_key(Name) -> Name.

%% Replaces the parts of a name that the tables or the match specs misread, see above. A tuple and a list
%% are rebuilt with their elements escaped, and anything else is returned as it is.
-spec escape_term(term()) -> term().
escape_term(Term) when is_float(Term) ->
    {0.5, f, <<Term/float>>};
escape_term(Term) when is_atom(Term) ->
    case is_exact_term(Term) of
        true -> Term;
        false -> {0.5, a, atom_to_binary(Term)}
    end;
escape_term(Term) when is_tuple(Term) ->
    list_to_tuple([escape_term(Element) || Element <- tuple_to_list(Term)]);
escape_term([Head | Tail]) ->
    [escape_term(Head) | escape_term(Tail)];
escape_term(Term) when is_map(Term) ->
    {0.5, m, lists:sort([{escape_term(Key), escape_term(Value)} || Key := Value <- Term])};
escape_term(Term) when is_function(Term) ->
    {env, Env} = erlang:fun_info(Term, env),
    {0.5, u, Term, escape_term(Env)};
escape_term(Term) ->
    Term.

%% The name that escape_term/1 was given. A tuple that starts with 0.5 is an escaped part, any other
%% tuple and a list are rebuilt with their elements unescaped.
-spec unescape_term(term()) -> term().
unescape_term({0.5, f, <<Float/float>>}) ->
    Float;
unescape_term({0.5, a, AtomBin}) ->
    binary_to_atom(AtomBin);
unescape_term({0.5, m, Pairs}) ->
    maps:from_list([{unescape_term(Key), unescape_term(Value)} || {Key, Value} <- Pairs]);
unescape_term({0.5, u, Fun, _EscapedEnv}) ->
    Fun;
unescape_term(Term) when is_tuple(Term) ->
    list_to_tuple([unescape_term(Element) || Element <- tuple_to_list(Term)]);
unescape_term([Head | Tail]) ->
    [unescape_term(Head) | unescape_term(Tail)];
unescape_term(Term) ->
    Term.

-spec ensure_table_existence(Type :: ets:table_type(), TableId :: atom(), Scope :: atom()) -> any().
ensure_table_existence(Type, TableId, Scope) ->
    %% build name
    TableIdBin = list_to_binary(atom_to_list(TableId)),
    ScopeBin = list_to_binary(atom_to_list(Scope)),
    TableName = list_to_atom(binary_to_list(<<TableIdBin/binary, "_", ScopeBin/binary>>)),
    %% save to lookup table
    true = ets:insert(syn_table_names, {{TableId, Scope}, TableName}),
    %% check or create
    case ets:whereis(TableName) of
        undefined ->
            %% regarding decentralized_counters: <https://blog.erlang.org/scalable-ets-counters/>
            ets:new(TableName, [Type, public, named_table, {read_concurrency, true}] ++ ?ETS_OPTIMIZATIONS);

        _ ->
            ok
    end.
