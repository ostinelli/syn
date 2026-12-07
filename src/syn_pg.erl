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
-module(syn_pg).
-behaviour(syn_gen_scope).

%% API
-export([start_link/2]).
-export([subcluster_nodes/1]).
-export([join/4]).
-export([leave/3]).
-export([members/2]).
-export([member/3]).
-export([member_count/2, member_count/3]).
-export([is_member/3]).
-export([update_member/4]).
-export([local_members/2]).
-export([is_local_member/3]).
-export([count/1, count/2]).
-export([group_names/1, group_names/2]).
-export([publish/3]).
-export([local_publish/3]).
-export([multi_call/4, multi_call_reply/2]).

%% syn_gen_scope callbacks
-export([
    init/1,
    handle_call/3,
    handle_info/2,
    save_remote_data/3,
    get_local_data/1,
    purge_local_data_for_node/2
]).

%% internal
-export([multi_call_and_receive/5]).

%% macros
-define(MODULE_LOG_NAME, pg).

%% tests
-ifdef(TEST).
-export([add_to_local_table/7]).
-endif.

%% includes
-include("syn.hrl").

-include_lib("kernel/include/logger.hrl").

%% ===================================================================
%% API
%% ===================================================================
-spec start_link(Scope :: atom(), Options :: syn_scope_options()) ->
    {ok, Pid :: pid()} | {error, {already_started, Pid :: pid()}} | {error, Reason :: term()}.
start_link(Scope, Options) when is_atom(Scope) ->
    syn_gen_scope:start_link(?MODULE, ?MODULE_LOG_NAME, Scope, Options).

-spec subcluster_nodes(Scope :: atom()) -> [node()].
subcluster_nodes(Scope) ->
    syn_gen_scope:subcluster_nodes(?MODULE, Scope).

-spec members(Scope :: atom(), GroupName :: term()) -> [{Pid :: pid(), Meta :: term()}].
members(Scope, GroupName) ->
    do_get_members(Scope, GroupName, undefined, undefined).

-spec member(Scope :: atom(), GroupName :: term(), pid()) -> {pid(), Meta :: term()} | undefined.
member(Scope, GroupName, Pid) when is_pid(Pid) ->
    case do_get_members(Scope, GroupName, Pid, undefined) of
        [] -> undefined;
        [Member] -> Member
    end.

-spec member_count(Scope :: atom(), GroupName :: term()) -> non_neg_integer().
member_count(Scope, GroupName) ->
    do_member_count(Scope, GroupName, {'_', []}).

-spec member_count(Scope :: atom(), GroupName :: term(), Node :: node()) -> non_neg_integer().
member_count(Scope, GroupName, Node) ->
    do_member_count(Scope, GroupName, syn_backbone:node_match(Node, '$2')).

do_member_count(Scope, GroupName, {NodeParam, Guards}) ->
    case syn_backbone:get_table_name(syn_pg_by_name, Scope) of
        undefined ->
            error({invalid_scope, Scope});

        TableByName ->
            ets:select_count(TableByName, [{
                {{group_key(GroupName), '$1'}, '_', '_', '_', NodeParam},
                Guards,
                [true]
            }])
    end.

-spec is_member(Scope :: atom(), GroupName :: term(), pid()) -> boolean().
is_member(Scope, GroupName, Pid) ->
    case syn_backbone:get_table_name(syn_pg_by_name, Scope) of
        undefined ->
            error({invalid_scope, Scope});

        TableByName ->
            case find_pg_entry_by_name_and_pid(GroupName, Pid, TableByName) of
                undefined -> false;
                _ -> true
            end
    end.

-spec local_members(Scope :: atom(), GroupName :: term()) -> [{pid(), Meta :: term()}].
local_members(Scope, GroupName) ->
    do_get_members(Scope, GroupName, undefined, node()).

-spec do_get_members(Scope :: atom(), GroupName :: term(), pid() | undefined, Node :: node() | undefined) ->
    [{pid(), Meta :: term()}].
do_get_members(Scope, GroupName, Pid, Node) ->
    PidParam = case Pid of
        undefined -> '$2';
        _ -> Pid
    end,
    NodeParam = case Node of
        undefined -> '_';
        _ -> Node
    end,
    case syn_backbone:get_table_name(syn_pg_by_name, Scope) of
        undefined ->
            error({invalid_scope, Scope});

        TableByName ->
            ets:select(TableByName, [{
                {{group_key(GroupName), PidParam}, '$3', '_', '_', NodeParam},
                [],
                [{{PidParam, '$3'}}]
            }])
    end.

-spec is_local_member(Scope :: atom(), GroupName :: term(), pid()) -> boolean().
is_local_member(Scope, GroupName, Pid) ->
    case syn_backbone:get_table_name(syn_pg_by_name, Scope) of
        undefined ->
            error({invalid_scope, Scope});

        TableByName ->
            case find_pg_entry_by_name_and_pid(GroupName, Pid, TableByName) of
                {{_, _}, _, _, _, Node} when Node =:= node() -> true;
                _ -> false
            end
    end.

-spec join(Scope :: atom(), GroupName :: term(), Pid :: pid(), Meta :: term()) -> ok | {error, Reason :: term()}.
join(Scope, GroupName, Pid, Meta) ->
    case join_or_update(Scope, GroupName, Pid, Meta) of
        {ok, _} -> ok;
        {error, Reason} -> {error, Reason}
    end.

-spec update_member(Scope :: atom(), GroupName :: term(), Pid :: pid(), Fun :: function()) ->
    {ok, {Pid :: pid(), Meta :: term()}} | {error, Reason :: term()}.
update_member(Scope, GroupName, Pid, Fun) when is_function(Fun) ->
    join_or_update(Scope, GroupName, Pid, Fun).

-spec join_or_update(Scope :: atom(), GroupName :: term(), Pid :: pid(), MetaOrFun :: term() | function()) ->
    {ok, {Pid :: pid(), Meta :: term()}} | {error, Reason :: term()}.
join_or_update(Scope, GroupName, Pid, MetaOrFun) ->
    case syn_backbone:is_strict_mode() of
        true when Pid =/= self() ->
            {error, not_self};

        _ ->
            Node = node(Pid),
            Response = case Node =/= node() of
                true ->
                    %% the scope process of this node applies the result, in order with everything else the process'
                    %% node sends it, and replies once it has: a lookup on this node right after the call sees it,
                    %% except for the cases in "Calls for a process on another node" in INTERNALS.md
                    syn_gen_scope:call_ordered(?MODULE, Node, Scope,
                        {'3.5', join_or_update_on_node_ordered, GroupName, Pid, MetaOrFun});

                false ->
                    syn_gen_scope:call(?MODULE, Scope, {'3.5', join_or_update_on_node, GroupName, Pid, MetaOrFun})
            end,
            case Response of
                {ok, {Pid, Meta}} -> {ok, {Pid, Meta}};
                {error, Reason} -> {error, Reason};
                {raise, Class, Reason, Stacktrace} -> erlang:raise(Class, Reason, Stacktrace)
            end
    end.

-spec leave(Scope :: atom(), GroupName :: term(), pid()) -> ok | {error, Reason :: term()}.
leave(Scope, GroupName, Pid) ->
    case syn_backbone:get_table_name(syn_pg_by_name, Scope) of
        undefined ->
            error({invalid_scope, Scope});

        _ ->
            Node = node(Pid),
            case Node =/= node() of
                true -> syn_gen_scope:call_ordered(?MODULE, Node, Scope, {'3.5', leave_on_node_ordered, GroupName, Pid});
                false -> syn_gen_scope:call(?MODULE, Scope, {'3.5', leave_on_node, GroupName, Pid})
            end
    end.

-spec count(Scope :: atom()) -> non_neg_integer().
count(Scope) ->
    length(group_keys(Scope, {'_', []})).

-spec count(Scope :: atom(), Node :: node()) -> non_neg_integer().
count(Scope, Node) ->
    length(group_keys(Scope, syn_backbone:node_match(Node, '$2'))).

-spec group_names(Scope :: atom()) -> [GroupName :: term()].
group_names(Scope) ->
    group_names_of_keys(group_keys(Scope, {'_', []})).

-spec group_names(Scope :: atom(), Node :: node()) -> [GroupName :: term()].
group_names(Scope, Node) ->
    group_names_of_keys(group_keys(Scope, syn_backbone:node_match(Node, '$2'))).

-spec group_keys(Scope :: atom(), {NodeParam :: term(), Guards :: [tuple()]}) -> [GroupKey :: syn_pg_group_key()].
group_keys(Scope, {NodeParam, Guards}) ->
    case syn_backbone:get_table_name(syn_pg_by_name, Scope) of
        undefined ->
            error({invalid_scope, Scope});

        TableByName ->
            DuplicatedGroupKeys = ets:select(TableByName, [{
                {{'$1', '_'}, '_', '_', '_', NodeParam},
                Guards,
                ['$1']
            }]),
            lists:usort(DuplicatedGroupKeys)
    end.

-spec publish(Scope :: atom(), GroupName :: term(), Message :: term()) -> {ok, RecipientCount :: non_neg_integer()}.
publish(Scope, GroupName, Message) ->
    Members = members(Scope, GroupName),
    do_publish(Members, Message).

-spec local_publish(Scope :: atom(), GroupName :: term(), Message :: term()) -> {ok, RecipientCount :: non_neg_integer()}.
local_publish(Scope, GroupName, Message) ->
    Members = local_members(Scope, GroupName),
    do_publish(Members, Message).

-spec do_publish(Members :: [{Pid :: pid(), Meta :: term()}], Message :: term()) ->
    {ok, RecipientCount :: non_neg_integer()}.
do_publish(Members, Message) ->
    lists:foreach(fun({Pid, _Meta}) ->
        Pid ! Message
    end, Members),
    {ok, length(Members)}.

-spec multi_call(Scope :: atom(), GroupName :: term(), Message :: term(), Timeout :: non_neg_integer()) ->
    {
        Replies :: [{{pid(), Meta :: term()}, Reply :: term()}],
        BadReplies :: [{pid(), Meta :: term()}]
    }.
multi_call(Scope, GroupName, Message, Timeout) ->
    Self = self(),
    Members = members(Scope, GroupName),
    lists:foreach(fun({Pid, Meta}) ->
        spawn_link(?MODULE, multi_call_and_receive, [Self, Pid, Meta, Message, Timeout])
    end, Members),
    collect_replies(orddict:from_list(Members)).

-spec multi_call_reply({CallerPid :: term(), reference()}, Reply :: term()) -> any().
multi_call_reply({CallerPid, Ref}, Reply) ->
    CallerPid ! {syn_multi_call_reply, Ref, Reply}.

%% ===================================================================
%% Callbacks
%% ===================================================================

%% ----------------------------------------------------------------------------------------------------------
%% Init
%% ----------------------------------------------------------------------------------------------------------
-spec init(#state{}) -> {ok, HandlerState :: term()}.
init(State) ->
    %% purge remote & rebuild
    purge_pg_for_remote_nodes(State),
    rebuild_monitors(State),
    %% init
    HandlerState = #{},
    {ok, HandlerState}.

%% ----------------------------------------------------------------------------------------------------------
%% Call messages
%% ----------------------------------------------------------------------------------------------------------
-spec handle_call(Request :: term(), From :: {pid(), Tag :: term()}, #state{}) ->
    {reply, Reply :: term(), #state{}} |
    {reply, Reply :: term(), #state{}, timeout() | hibernate | {continue, term()}} |
    {noreply, #state{}} |
    {noreply, #state{}, timeout() | hibernate | {continue, term()}} |
    {stop, Reason :: term(), Reply :: term(), #state{}} |
    {stop, Reason :: term(), #state{}}.
handle_call({'3.5', join_or_update_on_node, GroupName, Pid, MetaOrFun}, _From, State) ->
    case join_or_update_on_node(node(), GroupName, Pid, MetaOrFun, State) of
        {ok, {_, _, Meta, _}} -> {reply, {ok, {Pid, Meta}}, State};
        {noop, Meta, _Time} -> {reply, {ok, {Pid, Meta}}, State};
        Error -> {reply, Error, State}
    end;

handle_call({'3.5', join_or_update_on_node_ordered, GroupName, Pid, MetaOrFun, Requester}, From, State) ->
    {RequesterNode, State1} = syn_gen_scope:discover_requester(Requester, State),
    case join_or_update_on_node(RequesterNode, GroupName, Pid, MetaOrFun, State1) of
        {ok, {_, _, Meta, Time}} ->
            Message = {'3.5', sync_join_reply, self(), GroupName, Pid, Meta, Time},
            syn_gen_scope:send_ordered_result(Requester, Message, {ok, {Pid, Meta}}, From, State1);

        {noop, Meta, Time} ->
            %% sent anyway, the requester may be missing the entry
            Message = {'3.5', sync_join_reply, self(), GroupName, Pid, Meta, Time},
            syn_gen_scope:send_ordered_result(Requester, Message, {ok, {Pid, Meta}}, From, State1);

        Error ->
            {reply, Error, State1}
    end;

handle_call({'3.5', leave_on_node, GroupName, Pid}, _From, State) ->
    case leave_on_node(node(), GroupName, Pid, State) of
        {ok, _Meta} -> {reply, ok, State};
        {error, Reason} -> {reply, {error, Reason}, State}
    end;

handle_call({'3.5', leave_on_node_ordered, GroupName, Pid, Requester}, From, State) ->
    {RequesterNode, State1} = syn_gen_scope:discover_requester(Requester, State),
    case leave_on_node(RequesterNode, GroupName, Pid, State1) of
        {ok, Meta} ->
            Message = {'3.5', sync_leave_reply, self(), GroupName, Pid, Meta},
            syn_gen_scope:send_ordered_result(Requester, Message, ok, From, State1);

        {error, Reason} ->
            {reply, {error, Reason}, State1}
    end;

handle_call(Request, From, #state{scope = Scope} = State) ->
    ?LOG_WARNING(#{handler => ?MODULE_LOG_NAME, scope => Scope,
                   event => unknown_call, from => From, msg => Request}),
    {reply, undefined, State}.

%% ----------------------------------------------------------------------------------------------------------
%% Info messages
%% ----------------------------------------------------------------------------------------------------------
-spec handle_info(Info :: timeout | term(), #state{}) ->
    {noreply, #state{}} |
    {noreply, #state{}, timeout() | hibernate | {continue, term()}} |
    {stop, Reason :: term(), #state{}}.
handle_info({'3.5', sync_join, ScopePid, GroupName, Pid, Meta, Time, Reason}, State) ->
    case is_from_owner(ScopePid, Pid, State) of
        true -> handle_pg_sync(GroupName, Pid, Meta, Time, Reason, State);
        false -> ok
    end,
    {noreply, State};

handle_info({'3.5', sync_join_reply, ScopePid, GroupName, Pid, Meta, Time, From}, State) ->
    case is_from_owner(ScopePid, Pid, State) of
        true -> handle_pg_sync(GroupName, Pid, Meta, Time, normal, State);
        false -> ok
    end,
    syn_gen_scope:reply_ordered(From, {ok, {Pid, Meta}}),
    {noreply, State};

handle_info({'3.5', sync_leave, ScopePid, GroupName, Pid, Meta, Reason}, State) ->
    case is_from_owner(ScopePid, Pid, State) of
        true -> handle_pg_leave_sync(GroupName, Pid, Meta, Reason, State);
        false -> ok
    end,
    {noreply, State};

handle_info({'3.5', sync_leave_reply, ScopePid, GroupName, Pid, Meta, From}, State) ->
    case is_from_owner(ScopePid, Pid, State) of
        true -> handle_pg_leave_sync(GroupName, Pid, Meta, normal, State);
        false -> ok
    end,
    syn_gen_scope:reply_ordered(From, ok),
    {noreply, State};

handle_info({'DOWN', _MRef, process, Pid, Reason}, #state{
    scope = Scope,
    event_handler = EventHandler,
    table_by_name = TableByName,
    table_by_pid = TableByPid
} = State) ->
    case find_pg_entries_by_pid(Pid, TableByPid) of
        [] ->
            ?LOG_WARNING(#{handler => ?MODULE_LOG_NAME, scope => Scope,
                           event => unknown_down, pid => Pid, reason => Reason});

        Entries ->
            lists:foreach(fun({{_Pid, GroupKey}, Meta, _, _, _}) ->
                GroupName = group_name(GroupKey),
                %% remove from table
                remove_key_from_local_table(GroupKey, Pid, TableByName, TableByPid),
                %% callback
                syn_event_handler:call_event_handler(EventHandler, on_process_left, [Scope, GroupName, Pid, Meta, Reason]),
                %% broadcast
                syn_gen_scope:broadcast({'3.5', sync_leave, self(), GroupName, Pid, Meta, Reason}, State)
            end, Entries)
    end,
    %% return
    {noreply, State};

handle_info(Info, #state{scope = Scope} = State) ->
    ?LOG_WARNING(#{handler => ?MODULE_LOG_NAME, scope => Scope,
                   event => unknown_info, msg => Info}),
    {noreply, State}.

%% ----------------------------------------------------------------------------------------------------------
%% Data callbacks
%% ----------------------------------------------------------------------------------------------------------
-spec get_local_data(State :: term()) -> {ok, Data :: term()}.
get_local_data(#state{table_by_name = TableByName}) ->
    {ok, get_pg_tuples_for_node(node(), TableByName)}.

-spec save_remote_data(RemoteNode :: node(), RemoteData :: term(), State :: term()) -> any().
save_remote_data(RemoteNode, PgTuplesOfRemoteNode, #state{scope = Scope} = State) ->
    reconcile_remote_pg_snapshot(RemoteNode, PgTuplesOfRemoteNode, State),
    %% insert/update tuples
    lists:foreach(fun({GroupName, Pid, Meta, Time}) ->
        handle_pg_sync(GroupName, Pid, Meta, Time, {syn_remote_scope_node_up, Scope, RemoteNode}, State)
    end, PgTuplesOfRemoteNode).

-spec purge_local_data_for_node(Node :: node(), State :: term()) -> any().
purge_local_data_for_node(Node, State) ->
    purge_pg_for_remote_node(Node, State).

%% ===================================================================
%% Internal
%% ===================================================================
-spec rebuild_monitors(#state{}) -> ok.
rebuild_monitors(#state{table_by_name = TableByName} = State) ->
    PgTuples = get_pg_tuples_for_node(node(), TableByName),
    do_rebuild_monitors(PgTuples, #{}, State).

-spec do_rebuild_monitors(
    [syn_pg_tuple()],
    #{pid() => reference()},
    #state{}
) -> ok.
do_rebuild_monitors([], _, _) -> ok;
do_rebuild_monitors([{GroupName, Pid, Meta, Time} | T], NewMRefs, #state{
    scope = Scope,
    event_handler = EventHandler,
    table_by_name = TableByName,
    table_by_pid = TableByPid
} = State) ->
    remove_from_local_table(GroupName, Pid, TableByName, TableByPid),
    case is_process_alive(Pid) of
        true ->
            case maps:find(Pid, NewMRefs) of
                error ->
                    MRef = erlang:monitor(process, Pid),
                    add_to_local_table(GroupName, Pid, Meta, Time, MRef, TableByName, TableByPid),
                    do_rebuild_monitors(T, maps:put(Pid, MRef, NewMRefs), State);

                {ok, MRef} ->
                    add_to_local_table(GroupName, Pid, Meta, Time, MRef, TableByName, TableByPid),
                    do_rebuild_monitors(T, NewMRefs, State)
            end;

        _ ->
            %% process died meanwhile, callback
            %% the remote callbacks will have been called when the scope process crash triggered them
            syn_event_handler:call_event_handler(EventHandler, on_process_left, [Scope, GroupName, Pid, Meta, undefined]),
            %% loop
            do_rebuild_monitors(T, NewMRefs, State)
    end.

-spec join_or_update_on_node(
    RequesterNode :: node(),
    GroupName :: term(),
    Pid :: pid(),
    MetaOrFun :: term() | function(),
    #state{}
) ->
    {ok, {CallbackMethod :: atom(), PreviousMeta :: term(), Meta :: term(), Time :: integer()}} |
    {noop, Meta :: term(), Time :: integer()} |
    {error, Reason :: term()} |
    {raise, Class :: atom(), Reason :: term(), Stacktrace :: list()}.
join_or_update_on_node(RequesterNode, GroupName, Pid, MetaOrFun, #state{
    table_by_name = TableByName,
    table_by_pid = TableByPid
} = State) ->
    case is_process_alive(Pid) of
        true ->
            case find_pg_entry_by_name_and_pid(GroupName, Pid, TableByName) of
                undefined when is_function(MetaOrFun) ->
                    {error, undefined};

                undefined ->
                    %% add
                    MRef = case find_monitor_for_pid(Pid, TableByPid) of
                        undefined -> erlang:monitor(process, Pid);  %% process is not monitored yet, create
                        MRef0 -> MRef0
                    end,
                    do_join_on_node(GroupName, Pid, undefined, MetaOrFun, MRef, normal, RequesterNode, on_process_joined, State);

                {{_, _}, TableMeta, TableTime, MRef, _} when is_function(MetaOrFun) ->
                    %% update with fun
                    try MetaOrFun(TableMeta) of
                        Meta when Meta =:= TableMeta ->
                            {noop, TableMeta, TableTime};

                        Meta ->
                            do_join_on_node(GroupName, Pid, TableMeta, Meta, MRef, normal, RequesterNode, on_group_process_updated, State)

                    catch Class:Reason:Stacktrace ->
                      ?LOG_ERROR(#{event => callback_error,
                                   class => Class, reason => Reason,
                                   callback => {pg_update, [TableMeta]},
                                   stacktrace => Stacktrace}),
                        {raise, Class, Reason, Stacktrace}
                    end;

                {{_, _}, MetaOrFun, TableTime, _, _} ->
                    %% re-joined with same meta
                    {noop, MetaOrFun, TableTime};

                {{_, _}, TableMeta, _, MRef, _} ->
                    %% re-joined with different meta
                    do_join_on_node(GroupName, Pid, TableMeta, MetaOrFun, MRef, normal, RequesterNode, on_group_process_updated, State)
            end;

        false ->
            {error, not_alive}
    end.

-spec leave_on_node(RequesterNode :: node(), GroupName :: term(), Pid :: pid(), #state{}) ->
    {ok, Meta :: term()} | {error, Reason :: term()}.
leave_on_node(RequesterNode, GroupName, Pid, #state{
    scope = Scope,
    event_handler = EventHandler,
    table_by_name = TableByName,
    table_by_pid = TableByPid
} = State) ->
    case find_pg_entry_by_name_and_pid(GroupName, Pid, TableByName) of
        undefined ->
            {error, not_in_group};

        {{_, _}, Meta, _, _, _} ->
            %% is this the last group process is in?
            maybe_demonitor(Pid, TableByPid),
            %% remove from table
            remove_from_local_table(GroupName, Pid, TableByName, TableByPid),
            %% callback
            syn_event_handler:call_event_handler(EventHandler, on_process_left, [Scope, GroupName, Pid, Meta, normal]),
            %% broadcast
            syn_gen_scope:broadcast({'3.5', sync_leave, self(), GroupName, Pid, Meta, normal}, [RequesterNode], State),
            %% return
            {ok, Meta}
    end.

-spec do_join_on_node(
    GroupName :: term(),
    Pid :: pid(),
    PreviousMeta :: term(),
    Meta :: term(),
    MRef :: reference() | undefined,
    Reason :: term(),
    RequesterNode :: node(),
    CallbackMethod :: atom(),
    #state{}
) ->
    {ok, {CallbackMethod :: atom(), PreviousMeta :: term(), Meta :: term(), Time :: integer()}}.
do_join_on_node(GroupName, Pid, PreviousMeta, Meta, MRef, Reason, RequesterNode, CallbackMethod, #state{
    scope = Scope,
    event_handler = EventHandler,
    table_by_name = TableByName,
    table_by_pid = TableByPid
} = State) ->
    Time = erlang:system_time(),
    %% add to local table
    add_to_local_table(GroupName, Pid, Meta, Time, MRef, TableByName, TableByPid),
    %% callback
    syn_event_handler:call_event_handler(EventHandler, CallbackMethod, [Scope, GroupName, Pid, Meta, Reason]),
    syn_event_handler:call_event_handler(EventHandler, CallbackMethod, [Scope, GroupName, Pid, PreviousMeta, Meta, normal]),
    %% broadcast
    syn_gen_scope:broadcast({'3.5', sync_join, self(), GroupName, Pid, Meta, Time, Reason}, [RequesterNode], State),
    %% return
    {ok, {CallbackMethod, PreviousMeta, Meta, Time}}.

%% ----------------------------------------------------------------------------------------------------------
%% Group names in the keys of the tables
%% ----------------------------------------------------------------------------------------------------------
%% The keys of the two tables are {GroupName, Pid} and {Pid, GroupName}. The tables are ordered_set, and they are
%% read with match specs that have the group name in their head. Both read some names as something else:
%%
%%   * An ordered_set compares keys with ==, to which a float and the integer of the same value are one key:
%%     {1, Pid} and {1.0, Pid} can't both be in the table.
%%   * A match spec head reads '_' as anything, an atom such as '$1' as a variable, and a map as any map that has
%%     these keys: the head {'_', Pid} matches every group, and #{a => 1} matches the group #{a => 1, b => 2}.
%%
%% Two names are one group only when they match (=:=). A name that holds none of the above is its own key, which is
%% the case of almost every name: an atom, an integer, a binary, a string, a pid, and the tuples and lists of these.
%% syn_backbone:is_exact_term/1 tells these names from the others.
%%
%% Any other name goes in the key as {0.5, EscapedGroupName}. In the escaped name the parts that get misread are
%% replaced, each with a tuple that starts with 0.5, and the rest of the name is as it was:
%%
%%   a float                         1.0         {0.5, f, <<1.0/float>>}
%%   '_', or an atom starting with $ '$1'        {0.5, a, <<"$1">>}
%%   a map                           #{a => 1}   {0.5, m, [{a, 1}]}       the escaped pairs, sorted
%%   a fun                           Fun         {0.5, u, Fun, EscapedEnvironment}
%%
%% For example:
%%
%%   group name       key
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
%% among its keys gets another key once the node takes another name, when distribution starts after the join.
%%
%% The name is escaped when a key is made (group_key/1) and unescaped when a name is read from a key
%% (group_name/1), so the rest of the module, the other nodes and the callbacks only see group names.
-spec group_key(GroupName :: term()) -> GroupKey :: syn_pg_group_key().
group_key(GroupName) ->
    case syn_backbone:is_exact_term(GroupName) of
        true -> GroupName;
        false -> {0.5, escape_group_name(GroupName)}
    end.

-spec group_name(GroupKey :: syn_pg_group_key()) -> GroupName :: term().
group_name({Float, EscapedGroupName}) when is_float(Float) -> unescape_group_name(EscapedGroupName);
group_name(GroupName) -> GroupName.

%% Replaces the parts of a group name that the tables or the match specs misread, see above. A tuple and a list
%% are rebuilt with their elements escaped, and anything else is returned as it is.
-spec escape_group_name(term()) -> term().
escape_group_name(Term) when is_float(Term) ->
    {0.5, f, <<Term/float>>};
escape_group_name(Term) when is_atom(Term) ->
    case syn_backbone:is_exact_term(Term) of
        true -> Term;
        false -> {0.5, a, atom_to_binary(Term)}
    end;
escape_group_name(Term) when is_tuple(Term) ->
    list_to_tuple([escape_group_name(Element) || Element <- tuple_to_list(Term)]);
escape_group_name([Head | Tail]) ->
    [escape_group_name(Head) | escape_group_name(Tail)];
escape_group_name(Term) when is_map(Term) ->
    {0.5, m, lists:sort([{escape_group_name(Key), escape_group_name(Value)} || Key := Value <- Term])};
escape_group_name(Term) when is_function(Term) ->
    {env, Env} = erlang:fun_info(Term, env),
    {0.5, u, Term, escape_group_name(Env)};
escape_group_name(Term) ->
    Term.

%% The group name that escape_group_name/1 was given. A tuple that starts with 0.5 is an escaped part, any other
%% tuple and a list are rebuilt with their elements unescaped.
-spec unescape_group_name(term()) -> term().
unescape_group_name({0.5, f, <<Float/float>>}) ->
    Float;
unescape_group_name({0.5, a, AtomBin}) ->
    binary_to_atom(AtomBin);
unescape_group_name({0.5, m, Pairs}) ->
    maps:from_list([{unescape_group_name(Key), unescape_group_name(Value)} || {Key, Value} <- Pairs]);
unescape_group_name({0.5, u, Fun, _EscapedEnv}) ->
    Fun;
unescape_group_name(Term) when is_tuple(Term) ->
    list_to_tuple([unescape_group_name(Element) || Element <- tuple_to_list(Term)]);
unescape_group_name([Head | Tail]) ->
    [unescape_group_name(Head) | unescape_group_name(Tail)];
unescape_group_name(Term) ->
    Term.

%% the list itself when no key in it holds an escaped group name, which is the usual case
-spec group_names_of_keys([GroupKey :: syn_pg_group_key()]) -> [GroupName :: term()].
group_names_of_keys(GroupKeys) ->
    case has_escaped_group_key(GroupKeys) of
        true -> [group_name(GroupKey) || GroupKey <- GroupKeys];
        false -> GroupKeys
    end.

-spec has_escaped_group_key([GroupKey :: syn_pg_group_key()]) -> boolean().
has_escaped_group_key([{Float, _} | _]) when is_float(Float) -> true;
has_escaped_group_key([_ | GroupKeys]) -> has_escaped_group_key(GroupKeys);
has_escaped_group_key([]) -> false.

%% the keys that hold an escaped group name are next to each other in the table, which makes this a lookup
-spec has_escaped_group_key_in_table(TableByName :: atom()) -> boolean().
has_escaped_group_key_in_table(TableByName) ->
    ets:select(TableByName, [{
        {{{0.5, '_'}, '_'}, '_', '_', '_', '_'},
        [],
        [true]
    }], 1) =/= '$end_of_table'.

%% Called by the scope process, the only one that writes to the tables: what the table holds when it gets checked
%% for escaped group names is what the select read.
-spec get_pg_tuples_for_node(Node :: node(), TableByName :: atom()) -> [syn_pg_tuple()].
get_pg_tuples_for_node(Node, TableByName) ->
    PgKeyTuples = ets:select(TableByName, [{
        {{'$1', '$2'}, '$3', '$4', '_', Node},
        [],
        [{{'$1', '$2', '$3', '$4'}}]
    }]),
    case has_escaped_group_key_in_table(TableByName) of
        true -> [{group_name(GroupKey), Pid, Meta, Time} || {GroupKey, Pid, Meta, Time} <- PgKeyTuples];
        false -> PgKeyTuples
    end.

-spec find_monitor_for_pid(Pid :: pid(), TableByPid :: atom()) -> reference() | undefined.
find_monitor_for_pid(Pid, TableByPid) when is_pid(Pid) ->
    %% we use select instead of lookup to limit the results and thus cover the case
    %% when a process is in multiple groups
    case ets:select(TableByPid, [{
        {{Pid, '_'}, '_', '_', '$5', '_'},
        [],
        ['$5']
    }], 1) of
        {[MRef], _} -> MRef;
        '$end_of_table' -> undefined
    end.

-spec find_pg_entry_by_name_and_pid(GroupName :: term(), Pid :: pid(), TableByName :: atom()) ->
    Entry :: syn_pg_entry() | undefined.
find_pg_entry_by_name_and_pid(GroupName, Pid, TableByName) ->
    case ets:lookup(TableByName, {group_key(GroupName), Pid}) of
        [] -> undefined;
        [Entry] -> Entry
    end.

-spec find_pg_entries_by_pid(Pid :: pid(), TableByPid :: atom()) -> GroupEntries :: [syn_pg_entry()].
find_pg_entries_by_pid(Pid, TableByPid) when is_pid(Pid) ->
    ets:select(TableByPid, [{
        {{Pid, '_'}, '_', '_', '_', '_'},
        [],
        ['$_']
    }]).

-spec maybe_demonitor(Pid :: pid(), TableByPid :: atom()) -> ok.
maybe_demonitor(Pid, TableByPid) ->
    %% select 2: if only 1 is returned it means that no other aliases exist for the Pid
    %% we use select instead of lookup to limit the results and thus cover the case
    %% when a process is in multiple groups
    case ets:select(TableByPid, [{
        {{Pid, '_'}, '_', '_', '$5', '_'},
        [],
        ['$5']
    }], 2) of
        {[MRef], _} when is_reference(MRef) ->
            %% no other aliases, demonitor
            erlang:demonitor(MRef, [flush]),
            ok;

        _ ->
            ok
    end.

-spec add_to_local_table(
    GroupName :: term(),
    Pid :: pid(),
    Meta :: term(),
    Time :: integer(),
    MRef :: undefined | reference(),
    TableByName :: atom(),
    TableByPid :: atom()
) -> true.
add_to_local_table(GroupName, Pid, Meta, Time, MRef, TableByName, TableByPid) ->
    GroupKey = group_key(GroupName),
    ets:insert(TableByName, {{GroupKey, Pid}, Meta, Time, MRef, node(Pid)}),
    ets:insert(TableByPid, {{Pid, GroupKey}, Meta, Time, MRef, node(Pid)}).

-spec remove_from_local_table(
    GroupName :: term(),
    Pid :: pid(),
    TableByName :: atom(),
    TableByPid :: atom()
) -> true.
remove_from_local_table(GroupName, Pid, TableByName, TableByPid) ->
    remove_key_from_local_table(group_key(GroupName), Pid, TableByName, TableByPid).

-spec remove_key_from_local_table(
    GroupKey :: syn_pg_group_key(),
    Pid :: pid(),
    TableByName :: atom(),
    TableByPid :: atom()
) -> true.
remove_key_from_local_table(GroupKey, Pid, TableByName, TableByPid) ->
    true = ets:delete(TableByName, {GroupKey, Pid}),
    true = ets:delete(TableByPid, {Pid, GroupKey}).

-spec purge_pg_for_remote_nodes(#state{}) -> any().
purge_pg_for_remote_nodes(#state{table_by_name = TableByName} = State) ->
    LocalNode = node(),
    DuplicatedRemoteNodes = ets:select(TableByName, [{
        {{'_', '_'}, '_', '_', '_', '$6'},
        [{'=/=', '$6', LocalNode}],
        ['$6']
    }]),
    RemoteNodes = ordsets:from_list(DuplicatedRemoteNodes),
    ordsets:fold(fun(RemoteNode, _) ->
        purge_pg_for_remote_node(RemoteNode, State)
    end, undefined, RemoteNodes).

-spec purge_pg_for_remote_node(Node :: atom(), #state{}) -> true.
purge_pg_for_remote_node(Node, #state{
    scope = Scope,
    event_handler = EventHandler,
    table_by_name = TableByName,
    table_by_pid = TableByPid
}) when Node =/= node() ->
    %% loop elements for callback
    PgTuples = get_pg_tuples_for_node(Node, TableByName),
    lists:foreach(fun({GroupName, Pid, Meta, _Time}) ->
        syn_event_handler:call_event_handler(EventHandler, on_process_left,
            [Scope, GroupName, Pid, Meta, {syn_remote_scope_node_down, Scope, Node}]
        )
    end, PgTuples),
    ets:match_delete(TableByName, {{'_', '_'}, '_', '_', '_', Node}),
    ets:match_delete(TableByPid, {{'_', '_'}, '_', '_', '_', Node}).

%% the full data of a node replaces what this node had from it: the entries it doesn't have anymore go
-spec reconcile_remote_pg_snapshot(Node :: node(), [syn_pg_tuple()], #state{}) -> ok.
reconcile_remote_pg_snapshot(Node, PgTuplesOfRemoteNode, #state{
    scope = Scope,
    event_handler = EventHandler,
    table_by_name = TableByName,
    table_by_pid = TableByPid
}) ->
    ExistingEntries = ets:select(TableByName, [{
        {{'$1', '$2'}, '$3', '_', '_', Node},
        [],
        [{{'$1', '$2', '$3'}}]
    }]),
    case ExistingEntries of
        [] ->
            ok;

        _ ->
            SnapshotKeys = maps:from_keys(
                [{group_key(GroupName), Pid} || {GroupName, Pid, _Meta, _Time} <- PgTuplesOfRemoteNode],
                []
            ),
            lists:foreach(fun({GroupKey, Pid, Meta}) ->
                case maps:is_key({GroupKey, Pid}, SnapshotKeys) of
                    true ->
                        ok;

                    false ->
                        GroupName = group_name(GroupKey),
                        remove_key_from_local_table(GroupKey, Pid, TableByName, TableByPid),
                        syn_event_handler:call_event_handler(EventHandler, on_process_left,
                            [Scope, GroupName, Pid, Meta, {syn_remote_scope_node_up, Scope, Node}]
                        )
                end
            end, ExistingEntries)
    end.

-spec handle_pg_sync(
    GroupName :: term(),
    Pid :: pid(),
    Meta :: term(),
    Time :: non_neg_integer(),
    Reason :: term(),
    #state{}
) -> any().
handle_pg_sync(GroupName, Pid, Meta, Time, Reason, #state{
    scope = Scope,
    event_handler = EventHandler,
    table_by_name = TableByName,
    table_by_pid = TableByPid
}) ->
    case find_pg_entry_by_name_and_pid(GroupName, Pid, TableByName) of
        undefined ->
            %% new
            add_to_local_table(GroupName, Pid, Meta, Time, undefined, TableByName, TableByPid),
            %% callback
            syn_event_handler:call_event_handler(EventHandler, on_process_joined, [Scope, GroupName, Pid, Meta, Reason]);

        {{_, _}, TableMeta, _, MRef, _} ->
            %% more recent (because it comes from the same node, which means that it's sequential)
            %% maybe updated meta or time only
            add_to_local_table(GroupName, Pid, Meta, Time, MRef, TableByName, TableByPid),
            %% callback (call only if meta update)
            case TableMeta =/= Meta of
                true ->
                    syn_event_handler:call_event_handler(EventHandler, on_group_process_updated, [Scope, GroupName, Pid, Meta, Reason]),
                    syn_event_handler:call_event_handler(EventHandler, on_group_process_updated, [Scope, GroupName, Pid, TableMeta, Meta, Reason]);
                _ -> ok
            end
    end.

-spec handle_pg_leave_sync(
    GroupName :: term(),
    Pid :: pid(),
    Meta :: term(),
    Reason :: term(),
    #state{}
) -> any().
handle_pg_leave_sync(GroupName, Pid, Meta, Reason, #state{
    scope = Scope,
    event_handler = EventHandler,
    table_by_name = TableByName,
    table_by_pid = TableByPid
}) ->
    case find_pg_entry_by_name_and_pid(GroupName, Pid, TableByName) of
        undefined ->
            %% not in table, nothing to do
            ok;

        _ ->
            %% remove from table
            remove_from_local_table(GroupName, Pid, TableByName, TableByPid),
            %% callback
            syn_event_handler:call_event_handler(EventHandler, on_process_left, [Scope, GroupName, Pid, Meta, Reason])
    end.

%% a message about Pid comes from the scope process this node knows for Pid's node
-spec is_from_owner(ScopePid :: pid(), Pid :: pid(), #state{}) -> boolean().
is_from_owner(ScopePid, Pid, State) ->
    node(ScopePid) =:= node(Pid) andalso syn_gen_scope:is_current_scope(ScopePid, State).

-spec multi_call_and_receive(
    CollectorPid :: pid(),
    Pid :: pid(),
    Meta :: term(),
    Message :: term(),
    Timeout :: non_neg_integer()
) -> any().
multi_call_and_receive(CollectorPid, Pid, Meta, Message, Timeout) ->
    %% monitor
    MRef = monitor(process, Pid),
    %% send
    Ref = make_ref(),
    From = {self(), Ref},
    Pid ! {syn_multi_call, Message, From, Meta},
    %% wait for reply
    receive
        {syn_multi_call_reply, Ref, Reply} ->
            erlang:demonitor(MRef, [flush]),
            CollectorPid ! {syn_reply, Pid, Reply};

        {'DOWN', MRef, _, _, _} ->
            CollectorPid ! {syn_bad_reply, Pid}

    after Timeout ->
        erlang:demonitor(MRef, [flush]),
        CollectorPid ! {syn_bad_reply, Pid}
    end.

-spec collect_replies(MembersOD :: orddict:orddict(pid(), Meta :: term())) ->
    {
        Replies :: [{{pid(), Meta :: term()}, Reply :: term()}],
        BadReplies :: [{pid(), Meta :: term()}]
    }.
collect_replies(MembersOD) ->
    collect_replies(MembersOD, [], []).

-spec collect_replies(
    MembersOD :: orddict:orddict(pid(), Meta :: term()),
    Replies :: [{{pid(), Meta :: term()}, Reply :: term()}],
    BadReplies :: [{pid(), Meta :: term()}]
) ->
    {
        Replies :: [{{pid(), Meta :: term()}, Reply :: term()}],
        BadReplies :: [{pid(), Meta :: term()}]
    }.
collect_replies([], Replies, BadReplies) -> {Replies, BadReplies};
collect_replies(MembersOD, Replies, BadReplies) ->
    receive
        {syn_reply, Pid, Reply} ->
            {Meta, MembersOD1} = orddict:take(Pid, MembersOD),
            collect_replies(MembersOD1, [{{Pid, Meta}, Reply} | Replies], BadReplies);

        {syn_bad_reply, Pid} ->
            {Meta, MembersOD1} = orddict:take(Pid, MembersOD),
            collect_replies(MembersOD1, Replies, [{Pid, Meta} | BadReplies])
    end.
