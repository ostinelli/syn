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

%% ===================================================================
%% @doc Exposes all of the global Process Registry and Process Group APIs.
%%
%% Syn implements Scopes. You may think of Scopes such as database tables, so a set of data elements,
%% but that's where the analogy ends.
%%
%% A Scope is a way to create a namespaced, logical overlay network running on top of the Erlang distribution cluster.
%% Nodes that belong to the same Scope will form a subcluster: they will synchronize data between themselves,
%% and themselves only.
%%
%% For instance, you may have nodes in your Erlang cluster that need to handle connections to users, and other nodes
%% that need to handle connections to physical devices. One approach is to create two Scopes: `users' and `devices',
%% where you can register your different types of connections.
%%
%% Scopes are therefore a way to properly namespace your logic, but they also allow to build considerably larger
%% scalable architectures, as it is possible to divide an Erlang cluster into subclusters which hold specific portions
%% of data.
%%
%% Please note any of the methods documented here will raise:
%% <ul>
%% <li>An `error({invalid_scope, Scope})' if the local node has not been added to the specified Scope.</li>
%% <li>An `error({invalid_remote_scope, Scope, RemoteNode})' if the Pid passed in as variable is running on a
%% node that has not been added to the specified Scope, if the remote scope process is temporarily down, or if that
%% node runs a version of Syn that this one doesn't sync with (see "Upgrading to 3.5 from an earlier version" in
%% the README).</li>
%% </ul>
%% @end
%% ===================================================================
-module(syn).

%% API
-export([start/0, stop/0]).
%% scopes
-export([node_scopes/0, add_node_to_scopes/1]).
-export([subcluster_nodes/2]).
-export([set_event_handler/1]).
%% registry
-export([lookup/2]).
-export([register/3, register/4, update_registry/3]).
-export([unregister/2]).
-export([registry_count/1, registry_count/2]).
-export([local_registry_count/1]).
-export([registered_names/2]).
-export([registry_select/2, registry_select_count/2]).
%% gen_server via interface
-export([register_name/2, unregister_name/1, whereis_name/1, send/2]).
%% groups
-export([members/2, member/3, is_member/3, update_member/4]).
-export([member_count/2, member_count/3]).
-export([local_members/2, is_local_member/3]).
-export([local_member_count/2]).
-export([join/3, join/4]).
-export([leave/3]).
-export([group_count/1, group_count/2]).
-export([local_group_count/1]).
-export([group_names/1, group_names/2]).
-export([local_group_names/1]).
-export([joined_groups/2]).
-export([group_entries/1]).
-export([publish/3]).
-export([local_publish/3]).
-export([multi_call/3, multi_call/4, multi_call_reply/2]).

%% macros
-define(DEFAULT_MULTI_CALL_TIMEOUT_MS, 5000).

%% API
%% ===================================================================
%% @doc Starts Syn manually.
%%
%% In most cases Syn will be started as one of your application's dependencies,
%% however you may use this helper method to start it manually.
-spec start() -> ok.
start() ->
    {ok, _} = application:ensure_all_started(syn),
    ok.

%% @doc Stops Syn manually.
-spec stop() -> ok | {error, Reason :: term()}.
stop() ->
    application:stop(syn).

%% ----- \/ scopes ---------------------------------------------------
%% @doc Retrieves the Scopes that the node has been added to.
-spec node_scopes() -> [atom()].
node_scopes() ->
    syn_sup:node_scopes().

%% @doc Add the local node to the specified `Scopes'.
%%
%% There are 2 ways to add a node to Scopes. One is by using this method, the other is to set the environment variable `syn'
%% with the key `scopes'. In this latter case, you're probably best off using an application configuration file:
%%
%% You only need to add a node to a scope once.
%% <h3>Elixir</h3>
%% ```
%% config :syn,
%%   scopes: [:devices, :users]
%% '''
%% <h3>Erlang</h3>
%% ```
%% {syn, [
%%   {scopes, [devices, users]}
%% ]}
%% '''
%%
%% <h2>Scope options</h2>
%% A Scope can be given as `{Scope, Options}', where `Options' is a map, both to this method and in the `scopes' key.
%%
%% The option `event_handler' sets the {@link syn_event_handler} module of the Scope. Syn uses this module for all of
%% the callbacks of the Scope, from its first event on, in place of the module of the node (see
%% {@link set_event_handler/1}). A callback that the module doesn't export is skipped for the Scope, and without
%% `resolve_registry_conflict/4' Syn resolves the conflicts of the Scope with its default rule. A library that uses
%% Syn can this way bring the module of its own Scopes, whatever the module of the node is.
%%
%% The module has to be the same on every node of the Scope, as it is for the module of the node. It is set when the
%% Scope starts and stays the same for as long as the Scope runs.
%%
%% This method raises an error if the options are not valid, if the module of `event_handler' can't be loaded, if
%% the node is in the Scope with other options, or if the Scope doesn't start. With the same options, or with the name of the Scope alone, it does
%% nothing for a Scope that the node is in. The Scopes are added in the order given, so the ones before a Scope that
%% raises an error are added. Syn doesn't start if a Scope of the `scopes' key has options that are not valid, or is
%% there twice.
%% <h3>Elixir</h3>
%% ```
%% config :syn,
%%   scopes: [:devices, {:users, %{event_handler: MyUsersEventHandler}}]
%% '''
%% <h3>Erlang</h3>
%% ```
%% {syn, [
%%   {scopes, [devices, {users, #{event_handler => my_users_event_handler}}]}
%% ]}
%% '''
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.add_node_to_scopes([:devices])
%% :ok
%% iex> :syn.add_node_to_scopes([{:users, %{event_handler: MyUsersEventHandler}}])
%% :ok
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:add_node_to_scopes([devices]).
%% ok
%% 2> syn:add_node_to_scopes([{users, #{event_handler => my_users_event_handler}}]).
%% ok
%% '''
-spec add_node_to_scopes(Scopes :: [atom() | {Scope :: atom(), Options :: #{event_handler => module()}}]) -> ok.
add_node_to_scopes(Scopes) when is_list(Scopes) ->
    lists:foreach(fun(Scope) ->
        syn_sup:add_node_to_scope(Scope)
    end, Scopes).

%% @doc Returns the nodes of the subcluster for the specified Scope.
-spec subcluster_nodes(Manager :: registry | pg, Scope :: atom()) -> [node()].
subcluster_nodes(registry, Scope) ->
    syn_registry:subcluster_nodes(Scope);
subcluster_nodes(pg, Scope) ->
    syn_pg:subcluster_nodes(Scope).

%% @doc Sets the handler module.
%%
%% Please see {@link syn_event_handler} for information on callbacks.
%%
%% Syn doesn't call this module for the events of a Scope that has an event handler of its own, see
%% {@link add_node_to_scopes/1}.
%%
%% There are 2 ways to set a handler module. One is by using this method, the other is to set the environment variable `syn'
%% with the key `event_handler'. In this latter case, you're probably best off using an application configuration file:
%%
%% <h3>Elixir</h3>
%% ```
%% config :syn,
%%   event_handler: MyCustomEventHandler
%% '''
%% <h3>Erlang</h3>
%% ```
%% {syn, [
%%   {event_handler, my_custom_event_handler}
%% ]}
%% '''
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.set_event_handler(MyCustomEventHandler)
%% :ok
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:set_event_handler(my_custom_event_handler).
%% ok
%% '''
-spec set_event_handler(module()) -> ok.
set_event_handler(Module) ->
    application:set_env(syn, event_handler, Module),
    %% ensure event handler is loaded
    syn_event_handler:ensure_event_handler_loaded().

%% ----- \/ registry -------------------------------------------------
%% @doc Looks up a registry entry in the specified Scope.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.register(:devices, "SN-123-456789", self())
%% :ok
%% iex> :syn.lookup(:devices, "SN-123-456789")
%% {#PID<0.105.0>, undefined}
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:register(devices, "SN-123-456789", self()).
%% ok
%% 2> syn:lookup(devices, "SN-123-456789").
%% {<0.79.0>, undefined}
%% '''
-spec lookup(Scope :: atom(), Name :: term()) -> {pid(), Meta :: term()} | undefined.
lookup(Scope, Name) ->
    syn_registry:lookup(Scope, Name).

%% @equiv register(Scope, Name, Pid, undefined)
%% @end
-spec register(Scope :: atom(), Name :: term(), Pid :: pid()) -> ok | {error, Reason :: term()}.
register(Scope, Name, Pid) ->
    register(Scope, Name, Pid, undefined).

%% @doc Registers a process with metadata in the specified Scope.
%%
%% You may register the same process with different names.
%% You may also re-register a process multiple times, for example if you need to update its metadata, however it is
%% recommended to be aware of the implications of updating metadata, see the <a href="options.html#strict_mode">`strict_mode'</a>
%% option for more information.
%%
%% If you want to update a process' metadata by modifying its existing one, you may consider using
%% {@link update_registry/3} instead.
%%
%% When a process gets registered, Syn will automatically monitor it.
%%
%% Possible error reasons:
%% <ul>
%% <li>`not_alive': The `pid()' being registered is not alive.</li>
%% <li>`taken': name is already registered with another `pid()'.</li>
%% <li>`not_self': the method is being called from a process other than `self()',
%% but <a href="options.html#strict_mode">`strict_mode'</a> is enabled.</li>
%% <li>`race_condition': the `pid()' runs on another node, which registered it, but meanwhile the local node got another
%% process for the name and shows that one instead. Conflict resolution then decides which process keeps the name: the
%% `pid()' can lose it, and the default resolution kills the process that loses. This is a rare occasion.</li>
%% </ul>
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.register(:devices, "SN-123-456789", self(), [meta: :one])
%% :ok
%% iex> :syn.lookup(:devices, "SN-123-456789")
%% {#PID<0.105.0>, [meta: :one]}
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:register(devices, "SN-123-456789", self(), [{meta, one}]).
%% ok
%% 2> syn:lookup(devices, "SN-123-456789").
%% {<0.105.0>,[{meta, one}]}
%% '''
%%
%% Processes can also be registered as `gen_server' names, by usage of via-tuples. This way, you can use the `gen_server'
%% API with these tuples without referring to the Pid directly. If you do so, you MUST use a `gen_server' name
%% in format:
%% <ul>
%% <li>`{Scope, Name}' or</li>
%% <li>`{Scope, Name, Meta}'</li>
%% </ul>
%% i.e. your via tuple will look like `{via, syn, {my_scope, <<"process name">>}}' or, with meta,
%% `{via, syn, {my_scope, <<"process name">>, process_meta}}'. See here below for examples.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> tuple = {:via, :syn, {:devices, "SN-123-456789"}}
%% {:via, :syn, {:devices, "SN-123-456789"}}
%% iex> GenServer.start_link(__MODULE__, [], name: tuple)
%% {:ok, #PID<0.105.0>}
%% iex> GenServer.call(tuple, :your_message)
%% :your_message
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> Tuple = {via, syn, {devices, "SN-123-456789"}}.
%% {via, syn, {devices, "SN-123-456789"}}
%% 2> gen_server:start_link(Tuple, your_module, []).
%% {ok, <0.79.0>}
%% 3> gen_server:call(Tuple, your_message).
%% your_message
%% '''
-spec register(Scope :: atom(), Name :: term(), Pid :: pid(), Meta :: term()) -> ok | {error, Reason :: term()}.
register(Scope, Name, Pid, Meta) ->
    syn_registry:register(Scope, Name, Pid, Meta).

%% @doc Updates the registered Name metadata in the specified Scope.
%%
%% Atomically calls Fun with the current metadata, and stores the return value as new metadata. It is
%% recommended to be aware of the implications of updating metadata, see the <a href="options.html#strict_mode">`strict_mode'</a>
%% option for more information.
%%
%% Possible error reasons:
%% <ul>
%% <li>`undefined': The Name cannot be found.</li>
%% <li>`not_alive': The registered `pid()' is not alive.</li>
%% <li>`taken': the process' node has the name registered with another `pid()'.</li>
%% <li>`not_self': the method is being called from a process other than the registered one,
%% but <a href="options.html#strict_mode">`strict_mode'</a> is enabled.</li>
%% <li>`race_condition': the `pid()' runs on another node, which updated it, but meanwhile the local node got another
%% process for the name and shows that one instead. Conflict resolution then decides which process keeps the name.
%% This is a rare occasion.</li>
%% </ul>
%%
%% Note: an error in the update fun will be raised in the calling process.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.register(:devices, "SN-123-456789", self(), 10)
%% :ok
%% iex> :syn.update_registry(:devices, "SN-123-456789", fn _pid, existing_meta -> existing_meta * 2 end)
%% {:ok, {#PID<0.105.0>, 20}}
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:register(devices, "SN-123-456789", self(), 10).
%% ok
%% 2> syn:update_registry(devices, "SN-123-456789", fun(_Pid, ExistingMeta) -> ExistingMeta * 2 end).
%% {ok, {<0.69.0>, 20}}
%% '''
-spec update_registry(Scope :: atom(), Name :: term(), Fun :: function()) ->
    {ok, {Pid :: pid(), Meta :: term()}} | {error, Reason :: term()}.
update_registry(Scope, Name, Fun) ->
    syn_registry:update(Scope, Name, Fun).

%% @doc Unregisters a process from specified Scope.
%%
%% Possible error reasons:
%% <ul>
%% <li>`undefined': name is not registered.</li>
%% <li>`race_condition': the local `pid()' does not correspond to the cluster value, so Syn will not succeed
%% unregistering the value and will wait for the cluster to synchronize. This is a rare occasion.</li>
%% </ul>
%%
%% You don't need to unregister names of processes that are about to die, since they are monitored by Syn
%% and they will be removed automatically.
-spec unregister(Scope :: atom(), Name :: term()) -> ok | {error, Reason :: term()}.
unregister(Scope, Name) ->
    syn_registry:unregister(Scope, Name).

%% @doc Returns the count of all registered processes for the specified Scope.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.registry_count(:devices)
%% 512473
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:registry_count(devices).
%% 512473
%% '''
-spec registry_count(Scope :: atom()) -> non_neg_integer().
registry_count(Scope) ->
    syn_registry:count(Scope).

%% @doc Returns the count of all registered processes for the specified Scope running on a node.
-spec registry_count(Scope :: atom(), Node :: node()) -> non_neg_integer().
registry_count(Scope, Node) ->
    syn_registry:count(Scope, Node).

%% @equiv registry_count(Scope, node())
%% @end
-spec local_registry_count(Scope :: atom()) -> non_neg_integer().
local_registry_count(Scope) ->
    registry_count(Scope, node()).

%% @doc Returns the names a process is registered with in the specified Scope, together with the metadata of each.
%%
%% The names are returned in no particular order. For a process on the local node that has died, the result
%% is an empty list.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.register(:devices, "SN-123-456789", self(), :meta)
%% :ok
%% iex> :syn.registered_names(:devices, self())
%% [{"SN-123-456789", :meta}]
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:register(devices, "SN-123-456789", self(), meta).
%% ok
%% 2> syn:registered_names(devices, self()).
%% [{"SN-123-456789", meta}]
%% '''
-spec registered_names(Scope :: atom(), Pid :: pid()) -> [{Name :: term(), Meta :: term()}].
registered_names(Scope, Pid) ->
    syn_registry:names(Scope, Pid).

%% @doc Runs a match specification on the registry entries of the specified Scope.
%%
%% `MatchSpec' is an <a href="https://www.erlang.org/doc/apps/erts/match_spec.html">ETS match specification</a>.
%% The head of each clause must be a `{Name, Pid, Meta}' tuple. Guards and bodies work as usual and can use the
%% variables bound in the head.
%%
%% Keep in mind that a match specification head treats `` '_' '' as a wildcard, atoms like `` '$1' '' as variables,
%% and a map as "any map that contains these keys". If the name you are looking for contains one of these, bind the
%% name to a variable and compare it in a guard instead, for example ``{'=:=', '$1', {const, '_'}}''.
%%
%% Avoid the special variable `` '$_' ''. It returns Syn's internal row, which starts with the name, the pid and the
%% metadata but contains other fields that are not part of the API.
%%
%% Unlike {@link lookup/2}, this can return the entry of a local process that has just died, until Syn has processed
%% its exit.
%%
%% Raises `error({invalid_match_spec, MatchSpec})' if `MatchSpec' is not a list of clauses with a `{Name, Pid, Meta}'
%% head. Invalid guards or bodies raise `badarg', as they do in ETS.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.register(:devices, "SN-123-456789", self(), %{area: 1})
%% :ok
%% iex> :syn.registry_select(:devices, [{{:"$1", :_, %{area: 1}}, [], [:"$1"]}])
%% ["SN-123-456789"]
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:register(devices, "SN-123-456789", self(), #{area => 1}).
%% ok
%% 2> syn:registry_select(devices, [{{'$1', '_', #{area => 1}}, [], ['$1']}]).
%% ["SN-123-456789"]
%% '''
-spec registry_select(Scope :: atom(), MatchSpec :: ets:match_spec()) -> [term()].
registry_select(Scope, MatchSpec) ->
    syn_registry:select(Scope, MatchSpec).

%% @doc Counts the registry entries of the specified Scope that match a match specification.
%%
%% An entry is counted when the body of the matching clause returns `true'. See {@link registry_select/2} for how
%% to write `MatchSpec'.
-spec registry_select_count(Scope :: atom(), MatchSpec :: ets:match_spec()) -> non_neg_integer().
registry_select_count(Scope, MatchSpec) ->
    syn_registry:select_count(Scope, MatchSpec).

%% ----- \/ gen_server via module interface --------------------------
%% @private
-spec register_name(Name :: term(), Pid :: pid()) -> yes | no.
register_name({Scope, Name}, Pid) ->
    register_name({Scope, Name, undefined}, Pid);
register_name({Scope, Name, Meta}, Pid) ->
    case register(Scope, Name, Pid, Meta) of
        ok -> yes;
        _ -> no
    end.

%% @private
-spec unregister_name(Name :: term()) -> term().
unregister_name({Scope, Name}) ->
    unregister_name(Scope, Name);
unregister_name({Scope, Name, _Meta}) ->
    unregister_name(Scope, Name).

%% @private
-spec unregister_name(Scope :: atom(), Name :: term()) -> term().
unregister_name(Scope, Name) ->
    case unregister(Scope, Name) of
        ok -> Name;
        _ -> nil
    end.

%% @private
-spec whereis_name(Name :: term()) -> pid() | undefined.
whereis_name({Scope, Name}) ->
    whereis_name(Scope, Name);
whereis_name({Scope, Name, _Meta}) ->
    whereis_name(Scope, Name).

%% @private
-spec whereis_name(Scope :: atom(), Name :: term()) -> pid() | undefined.
whereis_name(Scope, Name) ->
    case lookup(Scope, Name) of
        {Pid, _Meta} -> Pid;
        undefined -> undefined
    end.

%% @private
-spec send(Name :: term(), Message :: term()) -> pid() | {badarg, term()}.
send(Tuple, Message) ->
    case whereis_name(Tuple) of
        undefined ->
            {badarg, {Tuple, Message}};
        Pid ->
            Pid ! Message,
            Pid
    end.

%% ----- \/ groups ---------------------------------------------------
%% @doc Returns the list of all members for GroupName in the specified Scope.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.join(:devices, "area-1", self())
%% :ok
%% iex> :syn.members(:devices, "area-1")
%% [{#PID<0.105.0>, :undefined}]
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:join(devices, "area-1", self()).
%% ok
%% 2> syn:members(devices, "area-1").
%% [{<0.69.0>, undefined}]
%% '''
-spec members(Scope :: atom(), GroupName :: term()) -> [{Pid :: pid(), Meta :: term()}].
members(Scope, GroupName) ->
    syn_pg:members(Scope, GroupName).

%% @doc Returns the member for GroupName in the specified Scope.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.join(:devices, "area-1", self(), :meta)
%% :ok
%% iex> :syn.member(:devices, "area-1", self())
%% {#PID<0.105.0>, :meta}
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:join(devices, "area-1", self(), meta).
%% ok
%% 2> syn:member(devices, "area-1", self()).
%% {<0.69.0>, meta}
%% '''
-spec member(Scope :: atom(), GroupName :: term(), Pid :: pid()) -> {Pid :: pid(), Meta :: term()} | undefined.
member(Scope, GroupName, Pid) ->
    syn_pg:member(Scope, GroupName, Pid).

%% @doc Returns the count of all members for the specified Scope and GroupName.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.member_count(:devices, "abc123")
%% 512473
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:member_count(devices, "abc123").
%% 512473
%% '''
-spec member_count(Scope :: atom(), GroupName :: term()) -> non_neg_integer().
member_count(Scope, GroupName) ->
    syn_pg:member_count(Scope, GroupName).

%% @doc Returns the count of all members for the specified Scope and GroupName which have at least 1 process running on `Node'.
-spec member_count(Scope :: atom(), GroupName :: term(), Node :: node()) -> non_neg_integer().
member_count(Scope, GroupName, Node) ->
    syn_pg:member_count(Scope, GroupName, Node).

%% @doc Returns whether a `pid()' is a member of GroupName in the specified Scope.
-spec is_member(Scope :: atom(), GroupName :: term(), Pid :: pid()) -> boolean().
is_member(Scope, GroupName, Pid) ->
    syn_pg:is_member(Scope, GroupName, Pid).

%% @doc Updates the GroupName member metadata in the specified Scope.
%%
%% Atomically calls Fun with the current metadata, and stores the return value as new metadata. It is
%% recommended to be aware of the implications of updating metadata, see the <a href="options.html#strict_mode">`strict_mode'</a>
%% option for more information.
%%
%% Possible error reasons:
%% <ul>
%% <li>`undefined': The `pid()' cannot be found in GroupName.</li>
%% <li>`not_alive': The `pid()' is not alive.</li>
%% <li>`not_self': the method is being called from a process other than the member,
%% but <a href="options.html#strict_mode">`strict_mode'</a> is enabled.</li>
%% </ul>
%%
%% Note: an error in the update fun will be raised in the calling process.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.join(:devices, "area-1", self(), 10)
%% :ok
%% iex> :syn.update_member(:devices, "area-1", self(), fn existing_meta -> existing_meta * 2 end)
%% {:ok, {#PID<0.105.0>, 20}}
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:join(devices, "area-1", self(), 10).
%% ok
%% 2> syn:update_member(devices, "area-1", self(), fun(ExistingMeta) -> ExistingMeta * 2 end).
%% {ok, {<0.69.0>, 20}}
%% '''
-spec update_member(Scope :: atom(), GroupName :: term(), Pid :: pid(), Fun :: function()) ->
    {ok, {Pid :: pid(), Meta :: term()}} | {error, Reason :: term()}.
update_member(Scope, GroupName, Pid, Fun) ->
    syn_pg:update_member(Scope, GroupName, Pid, Fun).

%% @doc Returns the list of all members for GroupName in the specified Scope running on the local node.
-spec local_members(Scope :: atom(), GroupName :: term()) -> [{Pid :: pid(), Meta :: term()}].
local_members(Scope, GroupName) ->
    syn_pg:local_members(Scope, GroupName).

%% @doc Returns whether a `pid()' is a member of GroupName in the specified Scope running on the local node.
-spec is_local_member(Scope :: atom(), GroupName :: term(), Pid :: pid()) -> boolean().
is_local_member(Scope, GroupName, Pid) ->
    syn_pg:is_local_member(Scope, GroupName, Pid).

%% @equiv member_count(Scope, GroupName, node())
%% @end
-spec local_member_count(Scope :: atom(), GroupName :: term()) -> non_neg_integer().
local_member_count(Scope, GroupName) ->
    member_count(Scope, GroupName, node()).

%% @equiv join(Scope, GroupName, Pid, undefined)
%% @end
-spec join(Scope :: atom(), GroupName :: term(), Pid :: pid()) -> ok | {error, Reason :: term()}.
join(Scope, GroupName, Pid) ->
    join(Scope, GroupName, Pid, undefined).

%% @doc Adds a `pid()' with metadata to GroupName in the specified Scope.
%%
%% A process can join multiple groups.
%% A process may also join the same group multiple times, for example if you need to update its metadata, however it is
%% recommended to be aware of the implications of updating metadata, see the <a href="options.html#strict_mode">`strict_mode'</a>
%% option for more information.
%%
%% If you want to update a process' metadata by modifying its existing one, you may consider using
%% {@link update_member/4} instead.
%%
%% When a process joins a group, Syn will automatically monitor it.
%%
%% Possible error reasons:
%% <ul>
%% <li>`not_alive': The `pid()' being added is not alive.</li>
%% <li>`not_self': the method is being called from a process other than `self()',
%% but <a href="options.html#strict_mode">`strict_mode'</a> is enabled.</li>
%% </ul>
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.join(:devices, "area-1", self(), [meta: :one])
%% :ok
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:join(devices, "area-1", self(), [{meta, one}]).
%% ok
%% '''
-spec join(Scope :: atom(), GroupName :: term(), Pid :: pid(), Meta :: term()) -> ok | {error, Reason :: term()}.
join(Scope, GroupName, Pid, Meta) ->
    syn_pg:join(Scope, GroupName, Pid, Meta).

%% @doc Removes a `pid()' from GroupName in the specified Scope.
%%
%% Possible error reasons:
%% <ul>
%% <li>`not_in_group': The `pid()' is not in GroupName for the specified Scope.</li>
%% </ul>
%%
%% You don't need to remove processes that are about to die, since they are monitored by Syn and they will be removed
%% automatically from their groups.
-spec leave(Scope :: atom(), GroupName :: term(), Pid :: pid()) -> ok | {error, Reason :: term()}.
leave(Scope, GroupName, Pid) ->
    syn_pg:leave(Scope, GroupName, Pid).

%% @doc Returns the count of all the groups for the specified Scope.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.group_count(:users)
%% 321778
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:group_count(users).
%% 321778
%% '''
-spec group_count(Scope :: atom()) -> non_neg_integer().
group_count(Scope) ->
    syn_pg:count(Scope).

%% @doc Returns the count of all the groups for the specified Scope which have at least 1 process running on `Node'.
-spec group_count(Scope :: atom(), Node :: node()) -> non_neg_integer().
group_count(Scope, Node) ->
    syn_pg:count(Scope, Node).

%% @equiv group_count(Scope, node())
%% @end
-spec local_group_count(Scope :: atom()) -> non_neg_integer().
local_group_count(Scope) ->
    group_count(Scope, node()).

%% @doc Returns the group names for the specified Scope.
%%
%% The order of the group names is not guaranteed to be the same on all calls.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.group_names(:users)
%% ["area-1", "area-2"]
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:group_names(users).
%% ["area-1", "area-2"]
%% '''
-spec group_names(Scope :: atom()) -> [GroupName :: term()].
group_names(Scope) ->
    syn_pg:group_names(Scope).

%% @doc Returns the group names for the specified Scope which have at least 1 process running on `Node'.
%%
%% The order of the group names is not guaranteed to be the same on all calls.
-spec group_names(Scope :: atom(), Node :: node()) -> [GroupName :: term()].
group_names(Scope, Node) ->
    syn_pg:group_names(Scope, Node).

%% @equiv group_names(Scope, node())
%% @end
-spec local_group_names(Scope :: atom()) -> [GroupName :: term()].
local_group_names(Scope) ->
    group_names(Scope, node()).

%% @doc Returns the groups a process is a member of in the specified Scope, together with its metadata in each.
%%
%% The groups are returned in no particular order.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.join(:users, "area-1", self(), :meta)
%% :ok
%% iex> :syn.joined_groups(:users, self())
%% [{"area-1", :meta}]
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:join(users, "area-1", self(), meta).
%% ok
%% 2> syn:joined_groups(users, self()).
%% [{"area-1", meta}]
%% '''
-spec joined_groups(Scope :: atom(), Pid :: pid()) -> [{GroupName :: term(), Meta :: term()}].
joined_groups(Scope, Pid) ->
    syn_pg:groups(Scope, Pid).

%% @doc Returns every member of every group in the specified Scope, as `{GroupName, Pid, Meta}' tuples.
%%
%% The entries are returned in no particular order. This copies all the group data the node holds for the Scope, so
%% it can be expensive on a large Scope.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.join(:users, "area-1", self(), :meta)
%% :ok
%% iex> :syn.group_entries(:users)
%% [{"area-1", #PID<0.105.0>, :meta}]
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:join(users, "area-1", self(), meta).
%% ok
%% 2> syn:group_entries(users).
%% [{"area-1", <0.69.0>, meta}]
%% '''
-spec group_entries(Scope :: atom()) -> [{GroupName :: term(), Pid :: pid(), Meta :: term()}].
group_entries(Scope) ->
    syn_pg:entries(Scope).

%% @doc Publish a message to all group members in the specified Scope.
%%
%% `RecipientCount' is the count of the intended recipients.
%%
%% <h2>Examples</h2>
%% <h3>Elixir</h3>
%% ```
%% iex> :syn.join(:users, "area-1", self())
%% :ok
%% iex> :syn.publish(:users, "area-1", :my_message)
%% {:ok,1}
%% iex> flush()
%% Shell got :my_message
%% :ok
%% '''
%% <h3>Erlang</h3>
%% ```
%% 1> syn:join(users, "area-1", self()).
%% ok
%% 2> syn:publish(users, "area-1", my_message).
%% {ok,1}
%% 3> flush().
%% Shell got my_message
%% ok
%% '''
-spec publish(Scope :: atom(), GroupName :: term(), Message :: term()) -> {ok, RecipientCount :: non_neg_integer()}.
publish(Scope, GroupName, Message) ->
    syn_pg:publish(Scope, GroupName, Message).

%% @doc Publish a message to all group members running on the local node in the specified Scope.
%%
%% Works similarly to {@link publish/3} for local processes.
-spec local_publish(Scope :: atom(), GroupName :: term(), Message :: term()) -> {ok, RecipientCount :: non_neg_integer()}.
local_publish(Scope, GroupName, Message) ->
    syn_pg:local_publish(Scope, GroupName, Message).

%% @equiv multi_call(Scope, GroupName, Message, 5000)
%% @end
-spec multi_call(Scope :: atom(), GroupName :: term(), Message :: term()) ->
    {
        Replies :: [{{pid(), Meta :: term()}, Reply :: term()}],
        BadReplies :: [{pid(), Meta :: term()}]
    }.
multi_call(Scope, GroupName, Message) ->
    multi_call(Scope, GroupName, Message, ?DEFAULT_MULTI_CALL_TIMEOUT_MS).

%% @doc Calls all group members in the specified Scope and collects their replies.
%%
%% When this call is issued, all members will receive a tuple in the format:
%%
%% `{syn_multi_call, Message, Caller, Meta}'
%%
%% To reply, every member MUST use the method {@link multi_call_reply/2}.
%%
%% Syn will wait up to the value specified in `Timeout' to receive all replies from the members.
%% The responses will be added to the `Replies' list, while the members that do not reply in time or that crash
%% before sending a reply will be added to the `BadReplies' list.
-spec multi_call(Scope :: atom(), GroupName :: term(), Message :: term(), Timeout :: non_neg_integer()) ->
    {
        Replies :: [{{pid(), Meta :: term()}, Reply :: term()}],
        BadReplies :: [{pid(), Meta :: term()}]
    }.
multi_call(Scope, GroupName, Message, Timeout) ->
    syn_pg:multi_call(Scope, GroupName, Message, Timeout).

%% @doc Allows a group member to reply to a multi call.
%%
%% See {@link multi_call/4} for info.
-spec multi_call_reply(Caller :: term(), Reply :: term()) -> any().
multi_call_reply(Caller, Reply) ->
    syn_pg:multi_call_reply(Caller, Reply).
