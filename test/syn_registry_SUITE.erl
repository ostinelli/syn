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
-module(syn_registry_SUITE).

%% callbacks
-export([all/0]).
-export([init_per_suite/1, end_per_suite/1]).
-export([groups/0, init_per_group/2, end_per_group/2]).
-export([init_per_testcase/2, end_per_testcase/2]).

%% tests
-export([
    one_node_via_register_unregister/1,
    one_node_via_register_unregister_with_metadata/1,
    one_node_strict_mode/1,
    one_node_names_are_not_patterns/1,
    one_node_one_row_by_pid_for_each_name/1,
    one_node_restart_puts_back_row_by_pid/1,
    one_node_row_by_pid_goes_before_row_by_name/1,
    one_node_scope_options/1,
    one_node_scope_event_handler/1,
    one_node_scope_event_handler_from_config/1,
    one_node_add_scopes_concurrently/1,
    one_node_add_scope_saves_running_scopes/1,
    one_node_repeated_restart/1,
    one_node_scope_stop_stops_sender/1,
    one_node_registered_names/1,
    one_node_registry_select/1,
    one_node_function_as_meta/1
]).
-export([
    three_nodes_discover/1,
    three_nodes_register_unregister_and_monitor/1,
    three_nodes_register_filter_unknown_node/1,
    three_nodes_cluster_changes/1,
    three_nodes_cluster_conflicts/1,
    three_nodes_custom_event_handler_reg_unreg/1,
    three_nodes_custom_event_handler_conflict_resolution/1,
    three_nodes_scope_event_handler/1,
    three_nodes_scope_event_handler_conflict_resolution/1,
    three_nodes_update/1,
    three_nodes_function_as_meta/1,
    three_nodes_ack_sync_reconciles_registry_snapshot/1,
    three_nodes_ack_sync_ordered_delivery/1,
    three_nodes_ack_sync_reconciles_large_snapshot/1,
    three_nodes_stale_snapshot_does_not_undo_remote_register/1,
    three_nodes_stale_snapshot_does_not_undo_remote_update/1,
    three_nodes_stale_snapshot_does_not_undo_remote_unregister/1,
    three_nodes_late_unregister_does_not_undo_remote_register/1,
    three_nodes_scope_down_does_not_undo_remote_register/1,
    three_nodes_crossed_remote_registers_resolve_conflict/1,
    three_nodes_remote_register_from_scope_process/1,
    three_nodes_remote_register_from_another_scope_process/1,
    three_nodes_remote_register_with_undiscovered_node/1,
    three_nodes_remote_register_from_hidden_node/1,
    three_nodes_remote_register_loses_conflict_resolved_elsewhere/1,
    three_nodes_ignored_registration_shown_when_newer_one_goes/1,
    three_nodes_kept_aside_registration_dropped_by_its_node/1,
    three_nodes_registration_set_aside_takes_over_with_reason/1,
    three_nodes_remote_register_while_other_registration_shown/1,
    three_nodes_resolution_kills_process_with_two_names/1,
    three_nodes_clock_going_backwards/1,
    three_nodes_ack_sync_from_unknown_node_keeps_remote/1,
    three_nodes_ack_sync_from_unknown_node_resolution_reaches_peer/1,
    three_nodes_resolver_keeps_neither_while_process_dies/1,
    three_nodes_process_dies_before_sending_its_list/1,
    three_nodes_resolver_runs_once_on_each_owner/1
]).
-export([
    four_nodes_concurrency/1
]).

%% include
-include_lib("common_test/include/ct.hrl").
-include_lib("syn/src/syn.hrl").

%% ===================================================================
%% Callbacks
%% ===================================================================

%% -------------------------------------------------------------------
%% Function: all() -> GroupsAndTestCases | {skip,Reason}
%% GroupsAndTestCases = [{group,GroupName} | TestCase]
%% GroupName = atom()
%% TestCase = atom()
%% Reason = any()
%% -------------------------------------------------------------------
all() ->
    [
        {group, one_node_registry},
        {group, three_nodes_registry},
        {group, four_nodes_registry}
    ].

%% -------------------------------------------------------------------
%% Function: groups() -> [Group]
%% Group = {GroupName,Properties,GroupsAndTestCases}
%% GroupName =  atom()
%% Properties = [parallel | sequence | Shuffle | {RepeatType,N}]
%% GroupsAndTestCases = [Group | {group,GroupName} | TestCase]
%% TestCase = atom()
%% Shuffle = shuffle | {shuffle,{integer(),integer(),integer()}}
%% RepeatType = repeat | repeat_until_all_ok | repeat_until_all_fail |
%%			   repeat_until_any_ok | repeat_until_any_fail
%% N = integer() | forever
%% -------------------------------------------------------------------
groups() ->
    [
        {one_node_registry, [shuffle], [
            one_node_via_register_unregister,
            one_node_via_register_unregister_with_metadata,
            one_node_strict_mode,
            one_node_names_are_not_patterns,
            one_node_one_row_by_pid_for_each_name,
            one_node_restart_puts_back_row_by_pid,
            one_node_row_by_pid_goes_before_row_by_name,
            one_node_scope_options,
            one_node_scope_event_handler,
            one_node_scope_event_handler_from_config,
            one_node_add_scopes_concurrently,
            one_node_add_scope_saves_running_scopes,
            one_node_repeated_restart,
            one_node_scope_stop_stops_sender,
            one_node_registered_names,
            one_node_registry_select,
            one_node_function_as_meta
        ]},
        {three_nodes_registry, [shuffle], [
            three_nodes_discover,
            three_nodes_register_unregister_and_monitor,
            three_nodes_register_filter_unknown_node,
            three_nodes_cluster_changes,
            three_nodes_cluster_conflicts,
            three_nodes_custom_event_handler_reg_unreg,
            three_nodes_custom_event_handler_conflict_resolution,
            three_nodes_scope_event_handler,
            three_nodes_scope_event_handler_conflict_resolution,
            three_nodes_update,
            three_nodes_function_as_meta,
            three_nodes_ack_sync_reconciles_registry_snapshot,
            three_nodes_ack_sync_ordered_delivery,
            three_nodes_ack_sync_reconciles_large_snapshot,
            three_nodes_stale_snapshot_does_not_undo_remote_register,
            three_nodes_stale_snapshot_does_not_undo_remote_update,
            three_nodes_stale_snapshot_does_not_undo_remote_unregister,
            three_nodes_late_unregister_does_not_undo_remote_register,
            three_nodes_scope_down_does_not_undo_remote_register,
            three_nodes_crossed_remote_registers_resolve_conflict,
            three_nodes_remote_register_from_scope_process,
            three_nodes_remote_register_from_another_scope_process,
            three_nodes_remote_register_with_undiscovered_node,
            three_nodes_remote_register_from_hidden_node,
            three_nodes_remote_register_loses_conflict_resolved_elsewhere,
            three_nodes_ignored_registration_shown_when_newer_one_goes,
            three_nodes_kept_aside_registration_dropped_by_its_node,
            three_nodes_registration_set_aside_takes_over_with_reason,
            three_nodes_remote_register_while_other_registration_shown,
            three_nodes_resolution_kills_process_with_two_names,
            three_nodes_clock_going_backwards,
            three_nodes_ack_sync_from_unknown_node_keeps_remote,
            three_nodes_ack_sync_from_unknown_node_resolution_reaches_peer,
            three_nodes_resolver_keeps_neither_while_process_dies,
            three_nodes_process_dies_before_sending_its_list,
            three_nodes_resolver_runs_once_on_each_owner
        ]},
        {four_nodes_registry, [shuffle], [
            four_nodes_concurrency
        ]}
    ].
%% -------------------------------------------------------------------
%% Function: init_per_suite(Config0) ->
%%				Config1 | {skip,Reason} |
%%              {skip_and_save,Reason,Config1}
%% Config0 = Config1 = [tuple()]
%% Reason = any()
%% -------------------------------------------------------------------
init_per_suite(Config) ->
    logger:set_primary_config(metadata, #{node => node()}),
    Config.

%% -------------------------------------------------------------------
%% Function: end_per_suite(Config0) -> void() | {save_config,Config1}
%% Config0 = Config1 = [tuple()]
%% -------------------------------------------------------------------
end_per_suite(_Config) ->
    ok.

%% -------------------------------------------------------------------
%% Function: init_per_group(GroupName, Config0) ->
%%				Config1 | {skip,Reason} |
%%              {skip_and_save,Reason,Config1}
%% GroupName = atom()
%% Config0 = Config1 = [tuple()]
%% Reason = any()
%% -------------------------------------------------------------------
init_per_group(three_nodes_registry, Config) ->
    do_init_per_group(three_nodes_registry, 3, Config);
init_per_group(four_nodes_registry, Config) ->
    do_init_per_group(four_nodes_registry, 4, Config);
init_per_group(_GroupName, Config) ->
    Config.

do_init_per_group(TestGroup, Count, Config) ->
    case syn_test_suite_helper:init_cluster(Count) of
        {error_initializing_cluster, Other} ->
            end_per_group(TestGroup, Config),
            ct:fail({could_not_init_cluster, Other});

        NodesConfig ->
            NodesConfig ++ Config
    end.

%% -------------------------------------------------------------------
%% Function: end_per_group(GroupName, Config0) ->
%%				void() | {save_config,Config1}
%% GroupName = atom()
%% Config0 = Config1 = [tuple()]
%% -------------------------------------------------------------------
end_per_group(three_nodes_registry, Config) ->
    syn_test_suite_helper:end_cluster(3, Config);
end_per_group(four_nodes_registry, Config) ->
    syn_test_suite_helper:end_cluster(4, Config);
end_per_group(_GroupName, _Config) ->
    syn_test_suite_helper:clean_after_test().

%% -------------------------------------------------------------------
%% Function: init_per_testcase(TestCase, Config0) ->
%%				Config1 | {skip,Reason} | {skip_and_save,Reason,Config1}
%% TestCase = atom()
%% Config0 = Config1 = [tuple()]
%% Reason = any()
%% -------------------------------------------------------------------
init_per_testcase(TestCase, Config) ->
    ct:pal("Starting test: ~p", [TestCase]),
    Config.

%% -------------------------------------------------------------------
%% Function: end_per_testcase(TestCase, Config0) ->
%%				void() | {save_config,Config1} | {fail,Reason}
%% TestCase = atom()
%% Config0 = Config1 = [tuple()]
%% Reason = any()
%% -------------------------------------------------------------------
end_per_testcase(_, Config) ->
    syn_test_suite_helper:reconnect_cluster(Config),
    syn_test_suite_helper:clean_after_test().

%% ===================================================================
%% Tests
%% ===================================================================
one_node_via_register_unregister(_Config) ->
    %% start syn
    ok = syn:start(),

    %% --->  scope
    syn:add_node_to_scopes([scope]),

    %% start gen server via syn
    GenServerNameCustom = {scope, <<"my proc">>},
    TupleCustom = {via, syn, GenServerNameCustom},
    {ok, PidCustom} = syn_test_gen_server:start_link(TupleCustom),

    %% retrieve
    {PidCustom, undefined} = syn:lookup(scope, <<"my proc">>),
    PidCustom = syn:whereis_name(GenServerNameCustom),

    %% call
    pong = syn_test_gen_server:ping(TupleCustom),

    %% send via syn
    syn:send(GenServerNameCustom, {self(), send_ping}),
    syn_test_suite_helper:assert_received_messages([
        reply_pong
    ]),

    %% stop server
    syn_test_gen_server:stop(TupleCustom),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> syn:lookup(scope, <<"my proc">>) end
    ),

    %% send via syn
    {badarg, {GenServerNameCustom, anything}} = (catch syn:send(GenServerNameCustom, anything)).

one_node_via_register_unregister_with_metadata(_Config) ->
    %% start syn
    ok = syn:start(),
    syn:add_node_to_scopes([scope]),

    %% start gen server via syn
    GenServerNameCustomMeta = {scope, <<"my proc">>, my_metadata},
    TupleCustomMeta = {via, syn, GenServerNameCustomMeta},
    {ok, PidCustom} = syn_test_gen_server:start_link(TupleCustomMeta),

    %% retrieve
    {PidCustom, my_metadata} = syn:lookup(scope, <<"my proc">>),
    PidCustom = syn:whereis_name(GenServerNameCustomMeta),
    PidCustom = syn:whereis_name({scope, <<"my proc">>}),

    %% call
    pong = syn_test_gen_server:ping(TupleCustomMeta),

    %% send via syn
    syn:send(GenServerNameCustomMeta, {self(), send_ping}),
    syn_test_suite_helper:assert_received_messages([
        reply_pong
    ]),

    %% stop server
    syn_test_gen_server:stop(TupleCustomMeta),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> syn:lookup(scope, <<"my proc">>) end
    ),

    %% send via syn
    {badarg, {GenServerNameCustomMeta, anything}} = (catch syn:send(GenServerNameCustomMeta, anything)).

one_node_strict_mode(_Config) ->
    %% start syn
    ok = syn:start(),
    syn:add_node_to_scopes([scope]),

    %% strict mode enabled
    application:set_env(syn, strict_mode, true),

    %% start process
    Pid = syn_test_suite_helper:start_process(),
    {error, not_self} = syn:register(scope, "strict-true", Pid, metadata),

    Self = self(),
    ok = syn:register(scope, "strict-true", Self, metadata),
    ok = syn:register(scope, "strict-true", Self, new_metadata),
    {Self, new_metadata} = syn:lookup(scope, "strict-true"),
    ok = syn:register(scope, "strict-true", Self),
    {Self, undefined} = syn:lookup(scope, "strict-true").

one_node_one_row_by_pid_for_each_name(_Config) ->
    %% The table by pid holds one row for each name of a process. Two names that compare equal without matching,
    %% such as 1 and 1.0, are two names.
    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope]),
    TableByPid = syn_backbone:get_table_name(syn_registry_by_pid, scope),
    Pid = syn_test_suite_helper:start_process(),
    RowsByPid = fun() ->
        lists:sort([
            {syn_backbone:term_of_exact_key(NameKey), Meta} ||
            {{P, NameKey}, Meta, _, _, _} <- ets:tab2list(TableByPid), P =:= Pid
        ])
    end,

    %% registering a name again, with another meta, replaces its row
    ok = syn:register(scope, <<"my proc">>, Pid, meta),
    ok = syn:register(scope, <<"my proc">>, Pid, new_meta),
    ok = syn:register(scope, 1, Pid, integer),
    ok = syn:register(scope, 1.0, Pid, float),
    ok = syn:register(scope, {1.0, #{k => '_'}}, Pid, escaped),
    ok = syn:register(scope, #{a => 1}, Pid, map_integer),
    ok = syn:register(scope, #{a => 1.0}, Pid, map_float),
    ok = syn:register(scope, 0.0, Pid, zero),
    ok = syn:register(scope, -0.0, Pid, minus_zero),
    true = RowsByPid() =:= lists:sort([
        {1, integer}, {1.0, float}, {{1.0, #{k => '_'}}, escaped}, {<<"my proc">>, new_meta},
        {#{a => 1}, map_integer}, {#{a => 1.0}, map_float}, {0.0, zero}, {-0.0, minus_zero}
    ]),
    ok = syn:unregister(scope, #{a => 1.0}),
    ok = syn:unregister(scope, -0.0),
    {Pid, map_integer} = syn:lookup(scope, #{a => 1}),
    {Pid, zero} = syn:lookup(scope, 0.0),
    ok = syn:unregister(scope, #{a => 1}),
    ok = syn:unregister(scope, 0.0),
    {Pid, integer} = syn:lookup(scope, 1),
    {Pid, float} = syn:lookup(scope, 1.0),

    %% unregistering a name removes its row only
    ok = syn:unregister(scope, 1.0),
    true = RowsByPid() =:= lists:sort([{1, integer}, {{1.0, #{k => '_'}}, escaped}, {<<"my proc">>, new_meta}]),
    {Pid, integer} = syn:lookup(scope, 1),
    undefined = syn:lookup(scope, 1.0),
    ok = syn:unregister(scope, {1.0, #{k => '_'}}),
    ok = syn:unregister(scope, <<"my proc">>),
    true = RowsByPid() =:= [{1, integer}],

    %% every name of the process goes when it dies
    ok = syn:register(scope, 1.0, Pid, float),
    ok = syn:register(scope, '_', Pid, wildcard),
    syn_test_suite_helper:kill_process(Pid),
    syn_test_suite_helper:assert_wait(0, fun() -> syn:registry_count(scope) end),
    [] = ets:tab2list(TableByPid).

one_node_restart_puts_back_row_by_pid(_Config) ->
    %% A scope process that dies while it registers or unregisters a name leaves the row by name without its row
    %% by pid. The scope process that replaces it puts the row by pid back and monitors the process.
    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope]),
    TableByPid = syn_backbone:get_table_name(syn_registry_by_pid, scope),
    Pid = syn_test_suite_helper:start_process(),
    ok = syn:register(scope, <<"my proc">>, Pid, meta),

    true = ets:delete(TableByPid, {Pid, <<"my proc">>}),
    [] = ets:tab2list(TableByPid),
    ScopePid = whereis(syn_registry_scope),
    exit(ScopePid, kill),
    syn_test_suite_helper:assert_wait(true, fun() ->
        NewScopePid = whereis(syn_registry_scope),
        is_pid(NewScopePid) andalso NewScopePid =/= ScopePid
    end),

    syn_test_suite_helper:assert_wait(
        [{{Pid, <<"my proc">>}, meta}],
        fun() -> [{Key, Meta} || {Key, Meta, _, _, _} <- ets:tab2list(TableByPid)] end
    ),
    {Pid, meta} = syn:lookup(scope, <<"my proc">>),

    %% the process is monitored: its name goes when it dies
    syn_test_suite_helper:kill_process(Pid),
    syn_test_suite_helper:assert_wait(0, fun() -> syn:registry_count(scope) end),
    [] = ets:tab2list(TableByPid).

one_node_row_by_pid_goes_before_row_by_name(_Config) ->
    %% The scope process writes the table by name first when it adds a name and the table by pid first when it
    %% removes one: if it dies in between, the row by name is the one that is left.
    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope]),
    TableByName = syn_backbone:get_table_name(syn_registry_by_name, scope),
    TableByPid = syn_backbone:get_table_name(syn_registry_by_pid, scope),
    ScopePid = whereis(syn_registry_scope),
    Pid = syn_test_suite_helper:start_process(),
    PidOther = syn_test_suite_helper:start_process(),
    %% the writes that TracedPid makes to the two tables while Fun runs
    TablesWrittenBy = fun(TracedPid, Fun) ->
        erlang:trace_pattern({ets, insert, 2}, true, [global]),
        erlang:trace_pattern({ets, delete, 2}, true, [global]),
        erlang:trace_pattern({ets, match_delete, 2}, true, [global]),
        erlang:trace_pattern({ets, select_delete, 2}, true, [global]),
        erlang:trace(TracedPid, true, [call]),
        Fun(),
        catch erlang:trace(TracedPid, false, [call]),
        erlang:trace_pattern({ets, '_', '_'}, false, [global]),
        Ref = erlang:trace_delivered(TracedPid),
        receive {trace_delivered, TracedPid, Ref} -> ok end,
        collect_table_writes([TableByName, TableByPid])
    end,
    TablesWritten = fun(Fun) ->
        TablesWrittenBy(ScopePid, fun() -> Fun(), _ = sys:get_state(ScopePid) end)
    end,

    %% register, update
    [{insert, TableByName}, {insert, TableByPid}] = TablesWritten(fun() ->
        ok = syn:register(scope, "my proc", Pid, meta)
    end),
    [{insert, TableByName}, {insert, TableByPid}] = TablesWritten(fun() ->
        ok = syn:register(scope, "my proc", Pid, new_meta)
    end),
    %% unregister
    [{delete, TableByPid}, {delete, TableByName}] = TablesWritten(fun() ->
        ok = syn:unregister(scope, "my proc")
    end),
    %% a name that holds a map
    [{insert, TableByName}, {insert, TableByPid}] = TablesWritten(fun() ->
        ok = syn:register(scope, #{k => 1}, Pid, meta)
    end),
    [{insert, TableByName}, {insert, TableByPid}] = TablesWritten(fun() ->
        ok = syn:register(scope, #{k => 1}, Pid, new_meta)
    end),
    [{delete, TableByPid}, {delete, TableByName}] = TablesWritten(fun() ->
        ok = syn:unregister(scope, #{k => 1})
    end),
    %% the process dies
    ok = syn:register(scope, "my proc", PidOther, meta),
    [{delete, TableByPid}, {delete, TableByName}] = TablesWritten(fun() ->
        syn_test_suite_helper:kill_process(PidOther),
        syn_test_suite_helper:assert_wait(0, fun() -> syn:registry_count(scope) end)
    end),
    %% the entries of a node that went down
    PidRemote = list_to_pid("<0.9999.0>"),
    RemoteNode = 'remote@nowhere',
    true = ets:insert(TableByName, {"remote proc", PidRemote, meta, 1, undefined, RemoteNode}),
    true = ets:insert(TableByPid, {{PidRemote, "remote proc"}, meta, 1, undefined, RemoteNode}),
    State = sys:get_state(ScopePid),
    PurgePid = spawn(fun() ->
        receive purge -> syn_registry:purge_local_data_for_node(RemoteNode, State) end
    end),
    PurgeWrites = TablesWrittenBy(PurgePid, fun() ->
        PurgeMRef = monitor(process, PurgePid),
        PurgePid ! purge,
        receive {'DOWN', PurgeMRef, process, PurgePid, _} -> ok end
    end),
    %% ets:match_delete/2 calls ets:select_delete/2
    [{match_delete, TableByPid}, {match_delete, TableByName}] =
        [Write || {Function, _} = Write <- PurgeWrites, Function =/= select_delete],
    0 = syn:registry_count(scope),

    %% a scope process that starts: it removes the entries of the other nodes, and replaces the rows of the
    %% processes of its node without removing them
    ok = syn:register(scope, "my proc", Pid, meta),
    true = ets:insert(TableByName, {"remote proc", PidRemote, meta, 1, undefined, RemoteNode}),
    true = ets:insert(TableByPid, {{PidRemote, "remote proc"}, meta, 1, undefined, RemoteNode}),
    {dictionary, Dictionary} = process_info(ScopePid, dictionary),
    SupPid = case proplists:get_value('$ancestors', Dictionary) of
        [SupName | _] when is_atom(SupName) -> whereis(SupName);
        [SupPid0 | _] -> SupPid0
    end,
    erlang:trace_pattern({ets, insert, 2}, true, [global]),
    erlang:trace_pattern({ets, delete, 2}, true, [global]),
    erlang:trace_pattern({ets, match_delete, 2}, true, [global]),
    erlang:trace(SupPid, true, [call, set_on_spawn]),
    exit(ScopePid, kill),
    syn_test_suite_helper:assert_wait(true, fun() ->
        NewScopePid = whereis(syn_registry_scope),
        is_pid(NewScopePid) andalso NewScopePid =/= ScopePid
    end),
    NewScopePid = whereis(syn_registry_scope),
    _ = sys:get_state(NewScopePid),
    erlang:trace(SupPid, false, [call, set_on_spawn]),
    erlang:trace(NewScopePid, false, [call, set_on_spawn]),
    erlang:trace_pattern({ets, '_', '_'}, false, [global]),
    NewRef = erlang:trace_delivered(NewScopePid),
    receive {trace_delivered, NewScopePid, NewRef} -> ok end,
    [{match_delete, TableByPid}, {match_delete, TableByName}, {insert, TableByName}, {insert, TableByPid}] =
        collect_table_writes([TableByName, TableByPid]),
    {Pid, meta} = syn:lookup(scope, "my proc"),
    1 = syn:registry_count(scope).

one_node_names_are_not_patterns(_Config) ->
    %% A name is any term, including the ones that a match pattern reads as a wildcard: '_', '$1' and maps.
    %% Registering and unregistering one of them leaves the other names of the process alone.

    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope]),

    Pid = syn_test_suite_helper:start_process(),
    PlainNames = [plain, {a, b}, #{k => 1, j => 2}, 1],
    PatternNames = ['_', '$1', {'$1', b}, {'_', b}, #{}, #{k => 1}, 1.0],
    lists:foreach(fun(Name) -> ok = syn:register(scope, Name, Pid, {meta, Name}) end, PlainNames),

    lists:foreach(fun(Name) ->
        {Name, undefined} = {Name, syn:lookup(scope, Name)},
        {Name, {error, undefined}} = {Name, syn:unregister(scope, Name)},
        ok = syn:register(scope, Name, Pid, {meta, Name}),
        %% a second time, with another meta
        ok = syn:register(scope, Name, Pid, {new_meta, Name}),
        {Name, {Pid, {new_meta, Name}}} = {Name, syn:lookup(scope, Name)},
        lists:foreach(fun(PlainName) ->
            {PlainName, {Pid, {meta, PlainName}}} = {PlainName, syn:lookup(scope, PlainName)}
        end, PlainNames)
    end, PatternNames),
    true = length(PlainNames) + length(PatternNames) =:= syn:registry_count(scope),
    true = length(PlainNames) + length(PatternNames) =:= syn:registry_count(scope, node()),
    lists:foreach(fun(NotANode) ->
        {NotANode, 0} = {NotANode, syn:registry_count(scope, NotANode)}
    end, ['_', '$1', 'not@anode']),

    lists:foreach(fun(Name) ->
        ok = syn:unregister(scope, Name),
        {Name, undefined} = {Name, syn:lookup(scope, Name)},
        lists:foreach(fun(PlainName) ->
            {PlainName, {Pid, {meta, PlainName}}} = {PlainName, syn:lookup(scope, PlainName)}
        end, PlainNames)
    end, PatternNames),
    true = length(PlainNames) =:= syn:registry_count(scope),

    %% the process is still monitored: its names go when it dies
    syn_test_suite_helper:kill_process(Pid),
    syn_test_suite_helper:assert_wait(0, fun() -> syn:registry_count(scope) end).

one_node_scope_options(_Config) ->
    %% A Scope is added by its name, or with its options. Options that are not valid are an error, and so are
    %% options other than the ones the Scope runs with.

    ok = application:set_env(syn, scopes, []),
    ok = syn:start(),
    ScopeOptions = #{event_handler => syn_test_event_handler_scope},

    %% not valid
    {'EXIT', {{invalid_scope_options, scope, #{unknown := 1}}, _}} =
        (catch syn:add_node_to_scopes([{scope, #{unknown => 1}}])),
    {'EXIT', {{invalid_scope_options, scope, #{unknown := 1}}, _}} =
        (catch syn:add_node_to_scopes([{scope, ScopeOptions#{unknown => 1}}])),
    {'EXIT', {{invalid_scope_options, scope, [{event_handler, syn_test_event_handler_scope}]}, _}} =
        (catch syn:add_node_to_scopes([{scope, [{event_handler, syn_test_event_handler_scope}]}])),
    {'EXIT', {{invalid_scope_options, scope, #{event_handler := "module"}}, _}} =
        (catch syn:add_node_to_scopes([{scope, #{event_handler => "module"}}])),
    {'EXIT', {{invalid_scope_options, scope, #{event_handler := undefined}}, _}} =
        (catch syn:add_node_to_scopes([{scope, #{event_handler => undefined}}])),
    {'EXIT', {{event_handler_not_loaded, scope, syn_test_no_such_module}, _}} =
        (catch syn:add_node_to_scopes([{scope, #{event_handler => syn_test_no_such_module}}])),
    {'EXIT', {{invalid_scope, "scope"}, _}} = (catch syn:add_node_to_scopes(["scope"])),
    {'EXIT', {{invalid_scope, {scope, ScopeOptions, more}}, _}} =
        (catch syn:add_node_to_scopes([{scope, ScopeOptions, more}])),
    [] = syn:node_scopes(),

    %% valid
    ok = syn:add_node_to_scopes([{scope, ScopeOptions}, scope_plain, {scope_no_options, #{}}]),
    [scope, scope_no_options, scope_plain] = lists:sort(syn:node_scopes()),

    %% the node is in these already: nothing to do by name, or with the same options
    ok = syn:add_node_to_scopes([scope, scope_plain, scope_no_options]),
    ok = syn:add_node_to_scopes([{scope, ScopeOptions}, {scope_plain, #{}}, {scope_no_options, #{}}]),
    [scope, scope_no_options, scope_plain] = lists:sort(syn:node_scopes()),

    %% other options
    {'EXIT', {{scope_options_mismatch, scope, ScopeOptions}, _}} =
        (catch syn:add_node_to_scopes([{scope, #{event_handler => syn_test_event_handler_callbacks}}])),
    {'EXIT', {{scope_options_mismatch, scope, ScopeOptions}, _}} =
        (catch syn:add_node_to_scopes([{scope, #{}}])),
    {'EXIT', {{scope_options_mismatch, scope_plain, #{}}, _}} =
        (catch syn:add_node_to_scopes([{scope_plain, ScopeOptions}])),
    [scope, scope_no_options, scope_plain] = lists:sort(syn:node_scopes()).

one_node_scope_event_handler(_Config) ->
    %% A Scope with an event handler uses it for all of its callbacks, the ones it doesn't export included.
    %% The other Scopes use the event handler of the node.

    ok = application:set_env(syn, scopes, []),
    ok = syn:start(),
    ok = syn:set_event_handler(syn_test_event_handler_callbacks),
    ok = syn:add_node_to_scopes([{scope, #{event_handler => syn_test_event_handler_scope}}, scope_plain]),

    TestPid = self(),
    LocalNode = node(),
    Pid = syn_test_suite_helper:start_process(),

    ok = syn:register(scope, "name", Pid, {recipient, TestPid, "meta"}),
    ok = syn:register(scope_plain, "name", Pid, {recipient, TestPid, "meta"}),
    syn_test_suite_helper:assert_received_messages([
        {scope_handler, on_process_registered, LocalNode, scope, "name", Pid, "meta", normal},
        {on_process_registered, LocalNode, scope_plain, "name", Pid, "meta", normal}
    ]),

    %% the event handler of the scope doesn't export these callbacks: nothing is called for it
    ok = syn:register(scope, "name", Pid, {recipient, TestPid, "new-meta"}),
    ok = syn:register(scope_plain, "name", Pid, {recipient, TestPid, "new-meta"}),
    ok = syn:unregister(scope, "name"),
    ok = syn:unregister(scope_plain, "name"),
    syn_test_suite_helper:assert_received_messages([
        {on_registry_process_updated, LocalNode, scope_plain, "name", Pid, "new-meta", normal},
        {on_registry_process_updated, LocalNode, scope_plain, "name", Pid, "meta", "new-meta", normal},
        {on_process_unregistered, LocalNode, scope_plain, "name", Pid, "new-meta", normal}
    ]),

    %% the event handler of the node changes, the one of the scope stays
    ok = syn:set_event_handler(syn_test_event_handler_resolution),
    ok = syn:register(scope, "name", Pid, {recipient, TestPid, "meta"}),
    syn_test_suite_helper:assert_received_messages([
        {scope_handler, on_process_registered, LocalNode, scope, "name", Pid, "meta", normal}
    ]),

    %% the scope processes restart with their event handler
    ScopePid = whereis(syn_registry_scope),
    syn_test_suite_helper:kill_scope_supervisors(),
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> is_pid(whereis(syn_registry_scope)) andalso whereis(syn_registry_scope) =/= ScopePid end
    ),
    syn_test_suite_helper:assert_wait(ok, fun() -> catch syn:register(scope, "other", Pid, {recipient, TestPid, "meta"}) end),
    syn_test_suite_helper:assert_received_messages([
        {scope_handler, on_process_registered, LocalNode, scope, "other", Pid, "meta", normal}
    ]),

    %% and so does syn
    ok = syn:stop(),
    ok = syn:start(),
    [scope, scope_plain] = lists:sort(syn:node_scopes()),
    ok = syn:register(scope, "name", Pid, {recipient, TestPid, "meta"}),
    ok = syn:register(scope_plain, "name", Pid, {recipient, TestPid, "meta"}),
    syn_test_suite_helper:assert_received_messages([
        {scope_handler, on_process_registered, LocalNode, scope, "name", Pid, "meta", normal},
        {on_process_registered, LocalNode, scope_plain, "name", Pid, "meta", normal}
    ]).

one_node_scope_event_handler_from_config(_Config) ->
    %% The Scopes of the configuration start with syn, with their options.

    TestPid = self(),
    LocalNode = node(),
    Pid = syn_test_suite_helper:start_process(),

    ok = application:set_env(syn, scopes, [{scope, #{event_handler => syn_test_event_handler_scope}}, scope_plain]),
    ok = syn:start(),
    [scope, scope_plain] = lists:sort(syn:node_scopes()),
    ok = syn:register(scope, "name", Pid, {recipient, TestPid, "meta"}),
    ok = syn:register(scope_plain, "name", Pid, {recipient, TestPid, "meta"}),
    syn_test_suite_helper:assert_received_messages([
        {scope_handler, on_process_registered, LocalNode, scope, "name", Pid, "meta", normal}
    ]),
    ok = syn:stop(),

    %% syn doesn't start with options that are not valid
    lists:foreach(fun({Scopes, Reason}) ->
        ok = application:set_env(syn, scopes, Scopes),
        {error, {syn, {Reason, _}}} = application:ensure_all_started(syn),
        undefined = whereis(syn_sup)
    end, [
        {[{scope, #{event_handler => syn_test_no_such_module}}], {event_handler_not_loaded, scope, syn_test_no_such_module}},
        {[scope_plain, {scope, #{unknown => 1}}], {invalid_scope_options, scope, #{unknown => 1}}},
        {[{scope, [{event_handler, syn_test_event_handler_scope}]}],
            {invalid_scope_options, scope, [{event_handler, syn_test_event_handler_scope}]}},
        {["scope"], {invalid_scope, "scope"}},
        {[scope, scope_plain, {scope, #{event_handler => syn_test_event_handler_scope}}], {duplicate_scope, scope}}
    ]).

one_node_add_scopes_concurrently(_Config) ->
    %% The node ends up in every Scope it gets added to, when the calls come at the same time too.

    ok = application:set_env(syn, scopes, []),
    ok = syn:start(),
    Scopes = [list_to_atom("scope_concurrent_" ++ integer_to_list(I)) || I <- lists:seq(1, 40)],
    TestPid = self(),
    Pids = [spawn_link(fun() ->
        receive go -> ok end,
        TestPid ! {self(), syn:add_node_to_scopes([Scope, {Scope, #{}}])}
    end) || Scope <- Scopes],
    [Pid ! go || Pid <- Pids],
    [receive {Pid, ok} -> ok after 30000 -> ct:fail("scope not added") end || Pid <- Pids],

    true = lists:sort(Scopes) =:= lists:sort(syn:node_scopes()),
    true = lists:sort(Scopes) =:= lists:sort(application:get_env(syn, scopes, [])),
    Pid = syn_test_suite_helper:start_process(),
    [ok = syn:register(Scope, "name", Pid) || Scope <- Scopes].

one_node_add_scope_saves_running_scopes(_Config) ->
    %% The environment holds the Scopes that run: adding a Scope that runs puts it back if it went missing, and a
    %% Scope that doesn't start is an error and is left out.

    ok = application:set_env(syn, scopes, [scope_config]),
    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope_added]),
    [scope_added, scope_config] = lists:sort(syn:node_scopes()),

    %% the environment loses the Scopes, as it does when the configuration is loaded again
    ok = application:unset_env(syn, scopes),
    [] = syn:node_scopes(),
    ok = syn:add_node_to_scopes([scope_added]),
    [scope_added, scope_config] = lists:sort(syn:node_scopes()),
    Pid = syn_test_suite_helper:start_process(),
    ok = syn:register(scope_added, "name", Pid),
    ok = syn:register(scope_config, "name", Pid),

    %% a scope process of this Scope can't take its name
    true = register(syn_registry_scope_not_started, self()),
    {'EXIT', {{scope_not_started, scope_not_started, _}, _}} = (catch syn:add_node_to_scopes([scope_not_started])),
    [scope_added, scope_config] = lists:sort(syn:node_scopes()),
    true = unregister(syn_registry_scope_not_started),
    ok = syn:add_node_to_scopes([scope_not_started]),
    [scope_added, scope_config, scope_not_started] = lists:sort(syn:node_scopes()),
    ok = syn:register(scope_not_started, "name", Pid).

one_node_repeated_restart(_Config) ->
    %% start syn
    ok = syn:start(),
    syn:add_node_to_scopes([scope]),
    ViaTuple = {via, syn, {scope, <<"my proc">>, my_metadata}},
    % Data races between the 'DOWN' handler and reads pre-registration reads
    % cause intermittent failures. Repeat count 100 is heuristically chosen as
    % it consistently surfaced the problem at the time of writing.
    RepeatCount = 100,
    StartStop = fun(_) ->
        {ok, Pid} = syn_test_gen_server:start_link(ViaTuple),
        gen_server:stop(Pid)
    end,
    lists:foreach(StartStop, lists:duplicate(RepeatCount, 0)).

one_node_scope_stop_stops_sender(_Config) ->
    %% the sender of a scope process sends what it has queued and stops with it, so that other nodes get its
    %% messages before its DOWN, and none from it once a new scope process has replaced it

    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope]),
    ScopePid = whereis(syn_registry_scope),
    {links, Links} = process_info(ScopePid, links),
    [SenderPid] = [Pid || Pid <- Links, is_pid(Pid),
        process_info(Pid, initial_call) =:= {initial_call, {syn_gen_scope, sender_loop, 0}}],
    MRef = monitor(process, SenderPid),
    ok = gen_server:stop(ScopePid),
    receive {'DOWN', MRef, process, SenderPid, normal} -> ok after 5000 -> ct:fail(sender_still_alive) end.

one_node_registered_names(_Config) ->
    %% registered_names/2 returns the names a process is registered with, and the metadata of each. It must handle
    %% tricky names correctly: names that are == but not =:= (1 and 1.0), and names that a match spec would read as a
    %% pattern ('_', '$1', maps).

    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope, scope_other]),
    Pid = syn_test_suite_helper:start_process(),
    PidOther = syn_test_suite_helper:start_process(),
    {'EXIT', {{invalid_scope, scope_unknown}, _}} = (catch syn:registered_names(scope_unknown, Pid)),
    [] = syn:registered_names(scope, Pid),

    Names = [{<<"my proc">>, meta}, {1, integer}, {1.0, float}, {'_', underscore}, {'$1', variable},
        {{'_', a}, tuple}, {#{a => 1}, map}, {#{a => 1, b => 2}, superset_map}, {['$$', 2.0], list}],
    [ok = syn:register(scope, Name, Pid, Meta) || {Name, Meta} <- Names],
    ok = syn:register(scope, <<"other proc">>, PidOther, other),
    ok = syn:register(scope_other, <<"other scope">>, Pid, other),
    true = lists:sort(Names) =:= lists:sort(syn:registered_names(scope, Pid)),
    [{<<"other proc">>, other}] = syn:registered_names(scope, PidOther),
    [{<<"other scope">>, other}] = syn:registered_names(scope_other, Pid),

    %% registering again replaces the metadata, and unregistering removes the name from the result
    ok = syn:register(scope, 1, Pid, new_integer),
    ok = syn:unregister(scope, 1.0),
    ok = syn:unregister(scope, '_'),
    true = lists:sort([{1, new_integer} | Names -- [{1, integer}, {1.0, float}, {'_', underscore}]])
        =:= lists:sort(syn:registered_names(scope, Pid)),

    %% a dead process has no names, even before Syn has processed its exit: the scope process is suspended so that
    %% it can't process the exit before the check
    ok = sys:suspend(syn_registry_scope),
    syn_test_suite_helper:kill_process(Pid),
    false = is_process_alive(Pid),
    true = syn:registry_count(scope) > 1,
    [] = syn:registered_names(scope, Pid),
    ok = sys:resume(syn_registry_scope),
    syn_test_suite_helper:assert_wait(1, fun() -> syn:registry_count(scope) end),
    [] = syn:registered_names(scope, Pid),
    [{<<"other proc">>, other}] = syn:registered_names(scope, PidOther).

one_node_registry_select(_Config) ->
    %% registry_select/2 and registry_select_count/2 run a match spec written for {Name, Pid, Meta} tuples.

    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope, scope_other]),
    Pid = syn_test_suite_helper:start_process(),
    PidOther = syn_test_suite_helper:start_process(),
    All = [{{'$1', '$2', '$3'}, [], [{{'$1', '$2', '$3'}}]}],
    {'EXIT', {{invalid_scope, scope_unknown}, _}} = (catch syn:registry_select(scope_unknown, All)),
    {'EXIT', {{invalid_scope, scope_unknown}, _}} = (catch syn:registry_select_count(scope_unknown, All)),
    [] = syn:registry_select(scope, All),
    0 = syn:registry_select_count(scope, [{{'_', '_', '_'}, [], [true]}]),

    ok = syn:register(scope, "one", Pid, {1, atom}),
    ok = syn:register(scope, "two", Pid, {2, atom}),
    ok = syn:register(scope, "three", PidOther, #{a => "a", b => "b"}),
    ok = syn:register(scope, '_', PidOther, underscore),
    ok = syn:register(scope_other, "other scope", Pid, {1, atom}),

    true = lists:sort([{"one", Pid, {1, atom}}, {"two", Pid, {2, atom}}, {"three", PidOther, #{a => "a", b => "b"}},
        {'_', PidOther, underscore}]) =:= lists:sort(syn:registry_select(scope, All)),
    4 = syn:registry_select_count(scope, [{{'_', '_', '_'}, [], [true]}]),
    %% select by name, by pid and by metadata
    [{Pid, {1, atom}}] = syn:registry_select(scope, [{{"one", '$1', '$2'}, [], [{{'$1', '$2'}}]}]),
    ["one", "two"] = lists:sort(syn:registry_select(scope, [{{'$1', Pid, '_'}, [], ['$1']}])),
    ["three"] = syn:registry_select(scope, [{{'$1', '_', #{b => "b"}}, [], ['$1']}]),
    [] = syn:registry_select(scope, [{{'$1', '_', {1.0, '_'}}, [], ['$1']}]),
    %% with guards, and with more than one clause
    ["two"] = syn:registry_select(scope, [{{'$1', '_', {'$2', atom}}, [{'>', '$2', 1}], ['$1']}]),
    1 = syn:registry_select_count(scope, [{{'_', '_', {'$1', atom}}, [{'>', '$1', 1}], [true]}]),
    2 = syn:registry_select_count(scope, [{{"one", '_', '_'}, [], [true]}, {{"three", '_', '_'}, [], [true]}]),
    %% a name like '_' would be a wildcard in the head, so it is compared in a guard instead
    [underscore] = syn:registry_select(scope, [{{'$1', '_', '$2'}, [{'=:=', '$1', {const, '_'}}], ['$2']}]),
    1 = syn:registry_select_count(scope, [{{'$1', '_', '_'}, [{'=:=', '$1', {const, '_'}}], [true]}]),
    %% '$_' is Syn's internal row, and the name is its first element
    ["one"] = syn:registry_select(scope, [{{"one", '_', '_'}, [], [{element, 1, '$_'}]}]),

    %% anything that is not a list of clauses with a {Name, Pid, Meta} head is rejected
    lists:foreach(fun(MatchSpec) ->
        {'EXIT', {{invalid_match_spec, MatchSpec}, _}} = (catch syn:registry_select(scope, MatchSpec)),
        {'EXIT', {{invalid_match_spec, MatchSpec}, _}} = (catch syn:registry_select_count(scope, MatchSpec))
    end, [[{'_', [], ['$_']}], [{{'_', '_'}, [], [true]}], [{{'_', '_', '_', '_'}, [], [true]}], not_a_list,
        [{{'_', '_', '_'}, [], [true]} | improper], [{{'_', '_', '_'}, [], [true]}, not_a_clause]]),
    %% other mistakes in a match spec are reported by ETS
    {'EXIT', {badarg, _}} = (catch syn:registry_select(scope, [{{'_', '_', '_'}, [{not_a_guard}], [true]}])),
    ok.

one_node_function_as_meta(_Config) ->
    %% A function given to register/4 is metadata like any other term, whatever its arity. Only update_registry/3
    %% calls a function to compute the metadata.
    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope]),
    Pid = syn_test_suite_helper:start_process(),
    Funs = [fun() -> zero end, fun(_) -> one end, fun(_, _) -> two end, fun lists:sort/1],
    lists:foreach(fun(Fun) ->
        ok = syn:register(scope, "name", Pid, Fun),
        {Pid, Fun} = syn:lookup(scope, "name"),
        [{"name", Fun}] = syn:registered_names(scope, Pid),
        %% registering the same function again changes nothing
        ok = syn:register(scope, "name", Pid, Fun)
    end, Funs),

    %% update_registry/3 calls its function, and can store a function too
    Stored = fun(_) -> stored end,
    {ok, {Pid, Stored}} = syn:update_registry(scope, "name", fun(_, _) -> Stored end),
    {Pid, Stored} = syn:lookup(scope, "name"),
    {ok, {Pid, 2}} = syn:update_registry(scope, "name", fun(_, _) -> 2 end),
    {error, undefined} = syn:update_registry(scope, "unknown", fun(_, _) -> 3 end),

    %% metadata that looks like what Syn wraps a function in stays as it is
    lists:foreach(fun(Meta) ->
        ok = syn:register(scope, "name", Pid, Meta),
        {Pid, Meta} = syn:lookup(scope, "name")
    end, [{'$syn_meta', Stored}, {'$syn_meta', value}, {'$syn_meta', {'$syn_meta', Stored}}]),

    %% the same for groups
    lists:foreach(fun(Fun) ->
        ok = syn:join(scope, "group", Pid, Fun),
        [{Pid, Fun}] = syn:members(scope, "group")
    end, Funs),
    {ok, {Pid, 1}} = syn:update_member(scope, "group", Pid, fun(_) -> 1 end),
    ok = syn:join(scope, "group", Pid, {'$syn_meta', Stored}),
    [{Pid, {'$syn_meta', Stored}}] = syn:members(scope, "group"),
    {error, undefined} = syn:update_member(scope, "other group", Pid, fun(_) -> 1 end).

three_nodes_function_as_meta(Config) ->
    %% A function given as metadata for a process of another node is metadata there too, and update functions
    %% sent to another node are still called.
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all]]),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg, node(), scope_all, [SlaveNode1, SlaveNode2]),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),

    Fun = fun lists:sort/1,
    ok = syn:register(scope_all, "remote", PidOn1, Fun),
    {PidOn1, Fun} = syn:lookup(scope_all, "remote"),
    syn_test_suite_helper:assert_wait({PidOn1, Fun}, fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "remote"]) end),
    {ok, {PidOn1, 7}} = syn:update_registry(scope_all, "remote", fun(_, _) -> 7 end),
    syn_test_suite_helper:assert_wait({PidOn1, 7}, fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "remote"]) end),

    ok = syn:join(scope_all, "group", PidOn1, Fun),
    [{PidOn1, Fun}] = syn:members(scope_all, "group"),
    syn_test_suite_helper:assert_wait([{PidOn1, Fun}], fun() -> rpc:call(SlaveNode2, syn, members, [scope_all, "group"]) end),
    {ok, {PidOn1, 8}} = syn:update_member(scope_all, "group", PidOn1, fun(_) -> 8 end),
    syn_test_suite_helper:assert_wait([{PidOn1, 8}], fun() -> rpc:call(SlaveNode1, syn, members, [scope_all, "group"]) end).

three_nodes_discover(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% add scopes partially with ENV
    ok = rpc:call(SlaveNode2, application, set_env, [syn, scopes, [scope_all]]),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_ab]),
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_ab, scope_bc, scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_bc, scope_c]]),

    %% subcluster_nodes should return invalid errors
    {'EXIT', {{invalid_scope, custom_abcdef}, _}} = (catch syn_registry:subcluster_nodes(custom_abcdef)),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_bc, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_c, []),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% disconnect node 2 (node 1 can still see node 2)
    syn_test_suite_helper:disconnect_node(SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_all, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_all, [node(), SlaveNode2]),

    %% reconnect node 2
    syn_test_suite_helper:connect_node(SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_bc, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_c, []),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% crash a scope process on 2
    rpc:call(SlaveNode2, syn_test_suite_helper, kill_process, [syn_registry_scope_bc]),
    rpc:call(SlaveNode2, syn_test_suite_helper, wait_process_name_ready, [syn_registry_scope_bc]),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_bc, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_c, []),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% crash scope supervisors on local
    syn_test_suite_helper:kill_scope_supervisors(),
    syn_test_suite_helper:wait_process_name_ready(syn_registry_scope_ab),
    syn_test_suite_helper:wait_process_name_ready(syn_registry_scope_all),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_bc, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_c, []),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_all, [node(), SlaveNode1]).

three_nodes_register_unregister_and_monitor(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_ab]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_ab, scope_bc]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_bc]]),

    %% start processes
    Pid = syn_test_suite_helper:start_process(),
    PidWithMeta = syn_test_suite_helper:start_process(),
    PidRemoteWithMetaOn1 = syn_test_suite_helper:start_process(SlaveNode1),

    %% retrieve
    undefined = syn:lookup(scope_ab, "scope_a"),
    undefined = rpc:call(SlaveNode1, syn, lookup, [scope_ab, "scope_a"]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, lookup, [scope_ab, "scope_a"])),
    undefined = syn:lookup(scope_ab, "scope_a_alias"),
    undefined = rpc:call(SlaveNode1, syn, lookup, [scope_ab, "scope_a_alias"]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, lookup, [scope_ab, "scope_a_alias"])),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, {remote_scoped_bc})),
    undefined = rpc:call(SlaveNode1, syn, lookup, [scope_bc, {remote_scoped_bc}]),
    undefined = rpc:call(SlaveNode2, syn, lookup, [scope_bc, {remote_scoped_bc}]),
    0 = syn:registry_count(scope_ab),
    0 = syn:registry_count(scope_ab, node()),
    0 = syn:registry_count(scope_ab, SlaveNode1),
    0 = syn:registry_count(scope_ab, SlaveNode2),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, SlaveNode2)),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, node()]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, SlaveNode2]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode2]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, node()])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, SlaveNode1])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, SlaveNode2])),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode2]),

    %% register
    ok = syn:register(scope_ab, "scope_a", Pid),
    ok = syn:register(scope_ab, "scope_a_alias", PidWithMeta, <<"with_meta">>),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:register(scope_bc, "scope_a", Pid)),
    {'EXIT', {{invalid_scope, non_existent_scope}, _}} = (catch syn:register(non_existent_scope, "scope_a", Pid)),
    ok = rpc:call(SlaveNode2, syn, register, [scope_bc, {remote_scoped_bc}, PidRemoteWithMetaOn1, <<"with_meta 1">>]),

    %% errors
    {error, taken} = syn:register(scope_ab, "scope_a", PidWithMeta),
    {error, not_alive} = syn:register(scope_ab, {"pid not alive"}, list_to_pid("<0.9999.0>")),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:register(scope_bc, "scope_a_noscope", Pid)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:unregister(scope_bc, "scope_a_noscope")),
    LocalNode = node(),
    {badrpc, {'EXIT', {{invalid_remote_scope, scope_bc, LocalNode}, _}}} = (catch rpc:call(SlaveNode1, syn, register, [scope_bc, "pid-outside", Pid])),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {Pid, undefined},
        fun() -> syn:lookup(scope_ab, "scope_a") end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, undefined},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_ab, "scope_a"]) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, lookup, [scope_ab, "scope_a"])),
    syn_test_suite_helper:assert_wait(
        {PidWithMeta, <<"with_meta">>},
        fun() -> syn:lookup(scope_ab, "scope_a_alias") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidWithMeta, <<"with_meta">>},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_ab, "scope_a_alias"]) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, lookup, [scope_ab, "scope_a_alias"])),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, {remote_scoped_bc})),
    syn_test_suite_helper:assert_wait(
        {PidRemoteWithMetaOn1, <<"with_meta 1">>},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, {remote_scoped_bc}]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteWithMetaOn1, <<"with_meta 1">>},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, {remote_scoped_bc}]) end
    ),
    2 = syn:registry_count(scope_ab),
    2 = syn:registry_count(scope_ab, node()),
    0 = syn:registry_count(scope_ab, SlaveNode1),
    0 = syn:registry_count(scope_ab, SlaveNode2),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, SlaveNode2)),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab]),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, node()]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, SlaveNode2]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode2]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, node()])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, SlaveNode1])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, SlaveNode2])),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode2]),

    %% re-register to edit meta
    ok = syn:register(scope_ab, "scope_a_alias", PidWithMeta, <<"with_meta_updated">>),

    syn_test_suite_helper:assert_wait(
        {PidWithMeta, <<"with_meta_updated">>},
        fun() -> syn:lookup(scope_ab, "scope_a_alias") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidWithMeta, <<"with_meta_updated">>},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_ab, "scope_a_alias"]) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, lookup, [scope_ab, "scope_a_alias"])),

    %% register remote
    ok = syn:register(scope_ab, "ab_on_1", PidRemoteWithMetaOn1, <<"ab-on-1">>),
    syn_test_suite_helper:assert_wait(
        {PidRemoteWithMetaOn1, <<"ab-on-1">>},
        fun() -> syn:lookup(scope_ab, "ab_on_1") end
    ),

    %% crash scope process to ensure that monitors get recreated & data received from other nodes
    syn_test_suite_helper:kill_process(syn_registry_scope_ab),
    syn_test_suite_helper:wait_process_name_ready(syn_registry_scope_ab),

    %% check remote has been sync'ed back
    syn_test_suite_helper:assert_wait(
        {PidRemoteWithMetaOn1, <<"ab-on-1">>},
        fun() -> syn:lookup(scope_ab, "ab_on_1") end
    ),

    %% kill process
    syn_test_suite_helper:kill_process(Pid),
    syn_test_suite_helper:kill_process(PidWithMeta),
    %% unregister processes
    {error, undefined} = (catch syn:unregister(scope_ab, <<"my proc with meta">>)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:unregister(scope_bc, <<"my proc with meta">>)),
    ok = rpc:call(SlaveNode1, syn, unregister, [scope_bc, {remote_scoped_bc}]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> syn:lookup(scope_ab, "scope_a") end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_ab, "scope_a"]) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, lookup, [scope_ab, "scope_a"])),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> syn:lookup(scope_ab, "scope_a_alias") end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_ab, "scope_a_alias"]) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, lookup, [scope_ab, "scope_a_alias"])),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, {remote_scoped_bc})),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, {remote_scoped_bc}]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, {remote_scoped_bc}]) end
    ),
    1 = syn:registry_count(scope_ab),
    0 = syn:registry_count(scope_ab, node()),
    1 = syn:registry_count(scope_ab, SlaveNode1),
    0 = syn:registry_count(scope_ab, SlaveNode2),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, SlaveNode2)),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, node()]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_ab, SlaveNode2]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode2]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, node()])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, SlaveNode1])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, registry_count, [scope_ab, SlaveNode2])),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode2]),

    %% errors
    {error, undefined} = syn:unregister(scope_ab, {invalid_name}),

    %% (simulate race condition)
    Pid1 = syn_test_suite_helper:start_process(),
    Pid2 = syn_test_suite_helper:start_process(),
    ok = syn:register(scope_ab, <<"my proc">>, Pid1),
    syn_test_suite_helper:assert_wait(
        {Pid1, undefined},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_ab, <<"my proc">>]) end
    ),
    remove_from_local_table(scope_ab, <<"my proc">>, Pid1),
    add_to_local_table(scope_ab, <<"my proc">>, Pid2, undefined, 0, undefined),
    {error, race_condition} = rpc:call(SlaveNode1, syn, unregister, [scope_ab, <<"my proc">>]).

three_nodes_register_filter_unknown_node(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn on 1 and 2
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_bc]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_bc]]),

    %% send sync message from out of scope node
    InvalidPid = syn_test_suite_helper:start_process(),
    {syn_registry_scope_bc, SlaveNode1} ! {'3.5', sync_register, self(), <<"proc-name">>, InvalidPid, undefined, os:system_time(millisecond), normal},

    %% check
    undefined = rpc:call(SlaveNode1, syn, lookup, [scope_bc, <<"proc-name">>]).

three_nodes_cluster_changes(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% disconnect 1 from 2
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% start syn on 1 and 2, nodes don't know of each other
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all, scope_bc]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all, scope_bc]]),

    %% start processes
    PidRemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidRemoteOn2 = syn_test_suite_helper:start_process(SlaveNode2),

    %% register
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc-1", PidRemoteOn1, "meta-1"]),
    ok = rpc:call(SlaveNode2, syn, register, [scope_all, "proc-2", PidRemoteOn2, "meta-2"]),
    ok = rpc:call(SlaveNode1, syn, register, [scope_bc, "BC-proc-1", PidRemoteOn1, "meta-1"]),
    ok = rpc:call(SlaveNode1, syn, register, [scope_bc, "BC-proc-1 alias", PidRemoteOn1, "meta-1 alias"]),

    %% form full cluster
    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope_all]),

    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> syn:lookup(scope_all, "proc-1") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn2, "meta-2"},
        fun() -> syn:lookup(scope_all, "proc-2") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-2"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-2"]) end
    ),
    2 = syn:registry_count(scope_all),
    0 = syn:registry_count(scope_all, node()),
    1 = syn:registry_count(scope_all, SlaveNode1),
    1 = syn:registry_count(scope_all, SlaveNode2),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode1]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode2]),
    2 = rpc:call(SlaveNode2, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode1]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode2]),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, "BC-proc-1")),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "BC-proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "BC-proc-1"]) end
    ),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, "BC-proc-1 alias")),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1 alias"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "BC-proc-1 alias"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1 alias"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "BC-proc-1 alias"]) end
    ),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc, SlaveNode2)),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, node()]),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode2]),
    2 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, node()]),
    2 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode2]),

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> syn:lookup(scope_all, "proc-1") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn2, "meta-2"},
        fun() -> syn:lookup(scope_all, "proc-2") end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-2"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-2"]) end
    ),
    2 = syn:registry_count(scope_all),
    0 = syn:registry_count(scope_all, node()),
    1 = syn:registry_count(scope_all, SlaveNode1),
    1 = syn:registry_count(scope_all, SlaveNode2),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode2]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, node()]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode1]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode2]),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, "BC-proc-1")),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "BC-proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "BC-proc-1"]) end
    ),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, "BC-proc-1 alias")),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1 alias"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "BC-proc-1 alias"]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "BC-proc-1 alias"]) end
    ),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc)),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, node()]),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode2]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode2]),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> syn:lookup(scope_all, "proc-1") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn2, "meta-2"},
        fun() -> syn:lookup(scope_all, "proc-2") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-2"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-2"]) end
    ),
    2 = syn:registry_count(scope_all),
    0 = syn:registry_count(scope_all, node()),
    1 = syn:registry_count(scope_all, SlaveNode1),
    1 = syn:registry_count(scope_all, SlaveNode2),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode1]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode2]),
    2 = rpc:call(SlaveNode2, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode1]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode2]),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, "BC-proc-1")),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "BC-proc-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "BC-proc-1"]) end
    ),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:lookup(scope_bc, "BC-proc-1 alias")),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1 alias"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "BC-proc-1 alias"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidRemoteOn1, "meta-1 alias"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "BC-proc-1 alias"]) end
    ),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:registry_count(scope_bc)),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, node()]),
    2 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode2]),
    2 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, node()]),
    2 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode2]).

three_nodes_cluster_conflicts(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all, scope_bc]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all, scope_bc]]),

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% start conflict processes
    Pid2RemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    Pid2RemoteOn2 = syn_test_suite_helper:start_process(SlaveNode2),

    %% --> conflict by netsplit
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc-confict-by-netsplit", Pid2RemoteOn1, "meta-1"]),
    syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
    ok = rpc:call(SlaveNode2, syn, register, [scope_all, "proc-confict-by-netsplit", Pid2RemoteOn2, "meta-2"]),
    ok = rpc:call(SlaveNode1, syn, register, [scope_bc, "proc-confict-by-netsplit-scoped", Pid2RemoteOn1, "meta-1"]),
    syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
    ok = rpc:call(SlaveNode2, syn, register, [scope_bc, "proc-confict-by-netsplit-scoped", Pid2RemoteOn2, "meta-2"]),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {Pid2RemoteOn2, "meta-2"},
        fun() -> syn:lookup(scope_all, "proc-confict-by-netsplit") end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid2RemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-confict-by-netsplit"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid2RemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-confict-by-netsplit"]) end
    ),
    1 = syn:registry_count(scope_all),
    0 = syn:registry_count(scope_all, node()),
    0 = syn:registry_count(scope_all, SlaveNode1),
    1 = syn:registry_count(scope_all, SlaveNode2),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, node()]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode1]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode2]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, node()]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode1]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode2]),
    syn_test_suite_helper:assert_wait(
        {Pid2RemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "proc-confict-by-netsplit-scoped"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid2RemoteOn2, "meta-2"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "proc-confict-by-netsplit-scoped"]) end
    ),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode1]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode2]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode1]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode2]),

    %% process alive
    syn_test_suite_helper:assert_wait(
        false,
        fun() -> rpc:call(SlaveNode1, erlang, is_process_alive, [Pid2RemoteOn1]) end
    ),
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> rpc:call(SlaveNode2, erlang, is_process_alive, [Pid2RemoteOn2]) end
    ),

    ok.

three_nodes_custom_event_handler_reg_unreg(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% add custom handler for callbacks (using ENV)
    rpc:call(SlaveNode2, application, set_env, [syn, event_handler, syn_test_event_handler_callbacks]),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add custom handler for callbacks (using method call)
    syn:set_event_handler(syn_test_event_handler_callbacks),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_callbacks]),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all]]),

    %% wait for full scope discovery
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% init
    LocalNode = node(),

    %% start process
    Pid = syn_test_suite_helper:start_process(),
    Pid2 = syn_test_suite_helper:start_process(),

    %% ---> on registration
    ok = syn:register(scope_all, "proc-handler", Pid, {recipient, self(), <<"meta">>}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "proc-handler", Pid, <<"meta">>, normal},
        {on_process_registered, SlaveNode1, scope_all, "proc-handler", Pid, <<"meta">>, normal},
        {on_process_registered, SlaveNode2, scope_all, "proc-handler", Pid, <<"meta">>, normal}
    ]),

    %% registration from another node
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc-handler-2", Pid2, {recipient, self(), <<"meta-for-2">>}]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "proc-handler-2", Pid2, <<"meta-for-2">>, normal},
        {on_process_registered, SlaveNode1, scope_all, "proc-handler-2", Pid2, <<"meta-for-2">>, normal},
        {on_process_registered, SlaveNode2, scope_all, "proc-handler-2", Pid2, <<"meta-for-2">>, normal}
    ]),

    %% ---> on meta update
    ok = syn:register(scope_all, "proc-handler", Pid, {recipient, self(), <<"new-meta">>}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_registry_process_updated, LocalNode, scope_all, "proc-handler", Pid, <<"new-meta">>, normal},
        {on_registry_process_updated, SlaveNode1, scope_all, "proc-handler", Pid, <<"new-meta">>, normal},
        {on_registry_process_updated, SlaveNode2, scope_all, "proc-handler", Pid, <<"new-meta">>, normal},
        {on_registry_process_updated, LocalNode, scope_all, "proc-handler", Pid, <<"meta">>, <<"new-meta">>, normal},
        {on_registry_process_updated, SlaveNode1, scope_all, "proc-handler", Pid, <<"meta">>, <<"new-meta">>, normal},
        {on_registry_process_updated, SlaveNode2, scope_all, "proc-handler", Pid, <<"meta">>, <<"new-meta">>, normal}
    ]),

    %% meta update from another node
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc-handler-2", Pid2, {recipient, self(), <<"meta-for-2-update">>}]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_registry_process_updated, LocalNode, scope_all, "proc-handler-2", Pid2, <<"meta-for-2-update">>, normal},
        {on_registry_process_updated, SlaveNode1, scope_all, "proc-handler-2", Pid2, <<"meta-for-2-update">>, normal},
        {on_registry_process_updated, SlaveNode2, scope_all, "proc-handler-2", Pid2, <<"meta-for-2-update">>, normal},
        {on_registry_process_updated, LocalNode, scope_all, "proc-handler-2", Pid2, <<"meta-for-2">>, <<"meta-for-2-update">>, normal},
        {on_registry_process_updated, SlaveNode1, scope_all, "proc-handler-2", Pid2, <<"meta-for-2">>, <<"meta-for-2-update">>, normal},
        {on_registry_process_updated, SlaveNode2, scope_all, "proc-handler-2", Pid2, <<"meta-for-2">>, <<"meta-for-2-update">>, normal}
    ]),

    %% ---> on unregister
    ok = syn:unregister(scope_all, "proc-handler"),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "proc-handler", Pid, <<"new-meta">>, normal},
        {on_process_unregistered, SlaveNode1, scope_all, "proc-handler", Pid, <<"new-meta">>, normal},
        {on_process_unregistered, SlaveNode2, scope_all, "proc-handler", Pid, <<"new-meta">>, normal}
    ]),

    %% unregister from another node
    ok = rpc:call(SlaveNode1, syn, unregister, [scope_all, "proc-handler-2"]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "proc-handler-2", Pid2, <<"meta-for-2-update">>, normal},
        {on_process_unregistered, SlaveNode1, scope_all, "proc-handler-2", Pid2, <<"meta-for-2-update">>, normal},
        {on_process_unregistered, SlaveNode2, scope_all, "proc-handler-2", Pid2, <<"meta-for-2-update">>, normal}
    ]),

    %% clean & check
    syn_test_suite_helper:kill_process(Pid),
    %% no messages
    syn_test_suite_helper:assert_empty_queue(),

    %% ---> after a netsplit
    PidRemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    ok = syn:register(scope_all, remote_on_1, PidRemoteOn1, {recipient, self(), <<"netsplit">>}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, normal},
        {on_process_registered, SlaveNode1, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, normal},
        {on_process_registered, SlaveNode2, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, normal}
    ]),

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, SlaveNode2, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, {syn_remote_scope_node_down, scope_all, SlaveNode1}}
    ]),

    %% ---> after a re-join
    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, SlaveNode2, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, {syn_remote_scope_node_up, scope_all, SlaveNode1}}
    ]),

    %% clean
    syn_test_suite_helper:kill_process(PidRemoteOn1),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, killed},
        {on_process_unregistered, SlaveNode1, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, killed},
        {on_process_unregistered, SlaveNode2, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, killed}
    ]),

    %% ---> after a conflict resolution
    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% start conflict processes
    Pid2RemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    Pid2RemoteOn2 = syn_test_suite_helper:start_process(SlaveNode2),

    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc-confict", Pid2RemoteOn1, {recipient, self(), <<"meta-1">>}]),
    syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
    ok = rpc:call(SlaveNode2, syn, register, [scope_all, "proc-confict", Pid2RemoteOn2, {recipient, self(), <<"meta-2">>}]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "proc-confict", Pid2RemoteOn1, <<"meta-1">>, normal},
        {on_process_unregistered, LocalNode, scope_all, "proc-confict", Pid2RemoteOn1, <<"meta-1">>, normal},
        {on_process_registered, LocalNode, scope_all, "proc-confict", Pid2RemoteOn2, <<"meta-2">>, normal},
        {on_process_registered, SlaveNode1, scope_all, "proc-confict", Pid2RemoteOn1, <<"meta-1">>, normal},
        {on_process_registered, SlaveNode2, scope_all, "proc-confict", Pid2RemoteOn2, <<"meta-2">>, normal}
    ]),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, SlaveNode1, scope_all, "proc-confict", Pid2RemoteOn1, <<"meta-1">>, syn_conflict_resolution},
        {on_process_registered, SlaveNode1, scope_all, "proc-confict", Pid2RemoteOn2, <<"meta-2">>, syn_conflict_resolution}
    ]),

    %% kill
    syn_test_suite_helper:kill_process(Pid2RemoteOn1),
    syn_test_suite_helper:kill_process(Pid2RemoteOn2),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "proc-confict", Pid2RemoteOn2, <<"meta-2">>, killed},
        {on_process_unregistered, SlaveNode1, scope_all, "proc-confict", Pid2RemoteOn2, <<"meta-2">>, killed},
        {on_process_unregistered, SlaveNode2, scope_all, "proc-confict", Pid2RemoteOn2, <<"meta-2">>, killed}
    ]),

    %% ---> don't call on monitor rebuild
    %% crash the scope process on local
    syn_test_suite_helper:kill_process(syn_registry_scope_all),
    syn_test_suite_helper:wait_process_name_ready(syn_registry_scope_all),

    %% no messages
    syn_test_suite_helper:assert_empty_queue(),

    %% ---> call if process died during the scope process crash
    TransientPid = syn_test_suite_helper:start_process(),
    ok = syn:register(scope_all, "transient-pid", TransientPid, {recipient, self(), "transient-meta"}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "transient-pid", TransientPid, "transient-meta", normal},
        {on_process_registered, SlaveNode1, scope_all, "transient-pid", TransientPid, "transient-meta", normal},
        {on_process_registered, SlaveNode2, scope_all, "transient-pid", TransientPid, "transient-meta", normal}
    ]),

    %% crash the scope process & fake a died process on local
    InvalidPid = list_to_pid("<0.9999.0>"),
    add_to_local_table(scope_all, "invalid-pid", InvalidPid, {recipient, self(), "invalid-meta"}, 0, undefined),
    syn_test_suite_helper:kill_process(syn_registry_scope_all),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "invalid-pid", InvalidPid, "invalid-meta", undefined},
        {on_process_unregistered, SlaveNode1, scope_all, "transient-pid", TransientPid, "transient-meta", {syn_remote_scope_node_down, scope_all, LocalNode}},
        {on_process_unregistered, SlaveNode2, scope_all, "transient-pid", TransientPid, "transient-meta", {syn_remote_scope_node_down, scope_all, LocalNode}},
        {on_process_registered, SlaveNode1, scope_all, "transient-pid", TransientPid, "transient-meta", {syn_remote_scope_node_up, scope_all, LocalNode}},
        {on_process_registered, SlaveNode2, scope_all, "transient-pid", TransientPid, "transient-meta", {syn_remote_scope_node_up, scope_all, LocalNode}}
    ]).

three_nodes_custom_event_handler_conflict_resolution(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% add custom handler for resolution & scopes (using ENV)
    rpc:call(SlaveNode2, application, set_env, [syn, event_handler, syn_test_event_handler_resolution]),
    rpc:call(SlaveNode2, application, set_env, [syn, scopes, [scope_all, scope_bc]]),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add custom handler for resolution (using method call)
    syn:set_event_handler(syn_test_event_handler_resolution),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_resolution]),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all, scope_bc]]),

    %% current node
    TestPid = self(),
    LocalNode = node(),

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% start conflict processes
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),

    %% --> conflict by netsplit
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc-confict-by-netsplit-custom", PidOn1, {recipient, TestPid, keepthis}]),
    syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
    ok = rpc:call(SlaveNode2, syn, register, [scope_all, "proc-confict-by-netsplit-custom", PidOn2, {recipient, TestPid, "meta-2"}]),
    ok = rpc:call(SlaveNode1, syn, register, [scope_bc, "proc-confict-by-netsplit-scoped-custom", PidOn1, {recipient, TestPid, keepthis}]),
    syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
    ok = rpc:call(SlaveNode2, syn, register, [scope_bc, "proc-confict-by-netsplit-scoped-custom", PidOn2, {recipient, TestPid, "meta-2"}]),

    %% check callbacks
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "proc-confict-by-netsplit-custom", PidOn1, keepthis, normal},
        {on_process_unregistered, LocalNode, scope_all, "proc-confict-by-netsplit-custom", PidOn1, keepthis, normal},
        {on_process_registered, LocalNode, scope_all, "proc-confict-by-netsplit-custom", PidOn2, "meta-2", normal},

        {on_process_registered, SlaveNode1, scope_all, "proc-confict-by-netsplit-custom", PidOn1, keepthis, normal},
        {on_process_registered, SlaveNode2, scope_all, "proc-confict-by-netsplit-custom", PidOn2, "meta-2", normal},
        {on_process_registered, SlaveNode1, scope_bc, "proc-confict-by-netsplit-scoped-custom", PidOn1, keepthis, normal},
        {on_process_registered, SlaveNode2, scope_bc, "proc-confict-by-netsplit-scoped-custom", PidOn2, "meta-2", normal}
    ]),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, keepthis}},
        fun() -> syn:lookup(scope_all, "proc-confict-by-netsplit-custom") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, keepthis}},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-confict-by-netsplit-custom"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, keepthis}},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-confict-by-netsplit-custom"]) end
    ),
    1 = syn:registry_count(scope_all),
    0 = syn:registry_count(scope_all, node()),
    1 = syn:registry_count(scope_all, SlaveNode1),
    0 = syn:registry_count(scope_all, SlaveNode2),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode2]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode2]),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, keepthis}},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "proc-confict-by-netsplit-scoped-custom"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, keepthis}},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "proc-confict-by-netsplit-scoped-custom"]) end
    ),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_bc, SlaveNode2]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_bc, SlaveNode2]),

    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "proc-confict-by-netsplit-custom", PidOn2, "meta-2", syn_conflict_resolution},
        {on_process_registered, LocalNode, scope_all, "proc-confict-by-netsplit-custom", PidOn1, keepthis, syn_conflict_resolution},

        {on_process_unregistered, SlaveNode2, scope_all, "proc-confict-by-netsplit-custom", PidOn2, "meta-2", syn_conflict_resolution},
        {on_process_registered, SlaveNode2, scope_all, "proc-confict-by-netsplit-custom", PidOn1, keepthis, syn_conflict_resolution},
        {on_process_unregistered, SlaveNode2, scope_bc, "proc-confict-by-netsplit-scoped-custom", PidOn2, "meta-2", syn_conflict_resolution},
        {on_process_registered, SlaveNode2, scope_bc, "proc-confict-by-netsplit-scoped-custom", PidOn1, keepthis, syn_conflict_resolution}
    ]),

    %% process alive (discarded process does not get killed with a custom handler)
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> rpc:call(SlaveNode1, erlang, is_process_alive, [PidOn1]) end
    ),
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> rpc:call(SlaveNode2, erlang, is_process_alive, [PidOn2]) end
    ),

    %% clean up default scope
    syn:unregister(scope_all, "proc-confict-by-netsplit-custom"),
    ok = rpc:call(SlaveNode1, syn, unregister, [scope_bc, "proc-confict-by-netsplit-scoped-custom"]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> syn:lookup(scope_all, "proc-confict-by-netsplit-custom") end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-confict-by-netsplit-custom"]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-confict-by-netsplit-custom"]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, "proc-confict-by-netsplit-scoped-custom"]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, "proc-confict-by-netsplit-scoped-custom"]) end
    ),

    %% check callbacks
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "proc-confict-by-netsplit-custom", PidOn1, keepthis, normal},
        {on_process_unregistered, SlaveNode1, scope_all, "proc-confict-by-netsplit-custom", PidOn1, keepthis, normal},
        {on_process_unregistered, SlaveNode2, scope_all, "proc-confict-by-netsplit-custom", PidOn1, keepthis, normal},
        {on_process_unregistered, SlaveNode1, scope_bc, "proc-confict-by-netsplit-scoped-custom", PidOn1, keepthis, normal},
        {on_process_unregistered, SlaveNode2, scope_bc, "proc-confict-by-netsplit-scoped-custom", PidOn1, keepthis, normal}
    ]),

    %% --> conflict by netsplit, which returns invalid pid
    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% register with meta with no 'keepthis' element
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc-confict-by-netsplit-custom-other-pid", PidOn1, {recipient, TestPid, "meta-1"}]),
    syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
    ok = rpc:call(SlaveNode2, syn, register, [scope_all, "proc-confict-by-netsplit-custom-other-pid", PidOn2, {recipient, TestPid, "meta-2"}]),

    %% check callbacks
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "proc-confict-by-netsplit-custom-other-pid", PidOn1, "meta-1", normal},
        {on_process_unregistered, LocalNode, scope_all, "proc-confict-by-netsplit-custom-other-pid", PidOn1, "meta-1", normal},
        {on_process_registered, LocalNode, scope_all, "proc-confict-by-netsplit-custom-other-pid", PidOn2, "meta-2", normal},

        {on_process_registered, SlaveNode1, scope_all, "proc-confict-by-netsplit-custom-other-pid", PidOn1, "meta-1", normal},
        {on_process_registered, SlaveNode2, scope_all, "proc-confict-by-netsplit-custom-other-pid", PidOn2, "meta-2", normal}
    ]),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% retrieve (names get freed)
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> syn:lookup(scope_all, "proc-confict-by-netsplit-custom-other-pid") end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-confict-by-netsplit-custom-other-pid"]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-confict-by-netsplit-custom-other-pid"]) end
    ),
    0 = syn:registry_count(scope_all),
    0 = syn:registry_count(scope_all, node()),
    0 = syn:registry_count(scope_all, SlaveNode1),
    0 = syn:registry_count(scope_all, SlaveNode2),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, node()]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode2]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, node()]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode2]),

    %% check callbacks
    assert_keep_neither_callbacks(
        SlaveNode1, SlaveNode2, scope_all, "proc-confict-by-netsplit-custom-other-pid", PidOn1, "meta-1", PidOn2, "meta-2"
    ),

    %% process alive (discarded process does not get killed with a custom handler)
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> rpc:call(SlaveNode1, erlang, is_process_alive, [PidOn1]) end
    ),
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> rpc:call(SlaveNode2, erlang, is_process_alive, [PidOn2]) end
    ),

    %% --> conflict by netsplit, which crashes

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% register with meta with no 'crash' element
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc-confict-by-netsplit-custom-crash", PidOn1, {recipient, TestPid, crash}]),
    syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
    ok = rpc:call(SlaveNode2, syn, register, [scope_all, "proc-confict-by-netsplit-custom-crash", PidOn2, {recipient, TestPid, crash}]),

    %% check callbacks
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "proc-confict-by-netsplit-custom-crash", PidOn1, crash, normal},
        {on_process_unregistered, LocalNode, scope_all, "proc-confict-by-netsplit-custom-crash", PidOn1, crash, normal},
        {on_process_registered, LocalNode, scope_all, "proc-confict-by-netsplit-custom-crash", PidOn2, crash, normal},

        {on_process_registered, SlaveNode1, scope_all, "proc-confict-by-netsplit-custom-crash", PidOn1, crash, normal},
        {on_process_registered, SlaveNode2, scope_all, "proc-confict-by-netsplit-custom-crash", PidOn2, crash, normal}
    ]),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% retrieve (names get freed)
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> syn:lookup(scope_all, "proc-confict-by-netsplit-custom-crash") end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc-confict-by-netsplit-custom-crash"]) end
    ),
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc-confict-by-netsplit-custom-crash"]) end
    ),
    0 = syn:registry_count(scope_all),
    0 = syn:registry_count(scope_all, node()),
    0 = syn:registry_count(scope_all, SlaveNode1),
    0 = syn:registry_count(scope_all, SlaveNode2),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, node()]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, registry_count, [scope_all, SlaveNode2]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, node()]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, registry_count, [scope_all, SlaveNode2]),

    %% check callbacks
    assert_keep_neither_callbacks(
        SlaveNode1, SlaveNode2, scope_all, "proc-confict-by-netsplit-custom-crash", PidOn1, crash, PidOn2, crash
    ),

    %% process alive (discarded process does not get killed with a custom handler)
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> rpc:call(SlaveNode1, erlang, is_process_alive, [PidOn1]) end
    ),
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> rpc:call(SlaveNode2, erlang, is_process_alive, [PidOn2]) end
    ).

three_nodes_scope_event_handler(Config) ->
    %% A Scope with its own event handler, set with the method on two nodes and with the configuration on the third,
    %% next to a Scope that uses the event handler of the node.

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    Nodes = [node(), SlaveNode1, SlaveNode2],
    ScopeOwn = {scope_own, #{event_handler => syn_test_event_handler_scope}},

    ok = rpc:call(SlaveNode2, application, set_env, [syn, scopes, [scope_all, ScopeOwn]]),
    [ok = rpc:call(Node, syn, start, []) || Node <- Nodes],
    [ok = rpc:call(Node, syn, set_event_handler, [syn_test_event_handler_callbacks]) || Node <- Nodes],
    ok = syn:add_node_to_scopes([scope_all, ScopeOwn]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all, ScopeOwn]]),
    [syn_test_suite_helper:assert_scope_subcluster(registry, Node, Scope, Nodes -- [Node])
        || Node <- Nodes, Scope <- [scope_all, scope_own]],

    TestPid = self(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),

    ok = syn:register(scope_all, "name", PidOn1, {recipient, TestPid, "meta"}),
    ok = syn:register(scope_own, "name", PidOn1, {recipient, TestPid, "meta"}),
    syn_test_suite_helper:assert_received_messages(
        [{on_process_registered, Node, scope_all, "name", PidOn1, "meta", normal} || Node <- Nodes] ++
        [{scope_handler, on_process_registered, Node, scope_own, "name", PidOn1, "meta", normal} || Node <- Nodes]
    ),

    %% the event handler of the scope doesn't export the callback: no node calls one for it
    ok = syn:unregister(scope_all, "name"),
    ok = syn:unregister(scope_own, "name"),
    syn_test_suite_helper:assert_received_messages(
        [{on_process_unregistered, Node, scope_all, "name", PidOn1, "meta", normal} || Node <- Nodes]
    ),
    [syn_test_suite_helper:assert_wait(undefined, fun() -> rpc:call(Node, syn, lookup, [scope_own, "name"]) end)
        || Node <- Nodes].

three_nodes_scope_event_handler_conflict_resolution(Config) ->
    %% The same conflict in two Scopes: the one with its own event handler resolves it with it, and keeps the
    %% process that the event handler of the node drops in the other Scope.

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    Nodes = [node(), SlaveNode1, SlaveNode2],
    ScopeOwn = {scope_own, #{event_handler => syn_test_event_handler_scope}},

    [ok = rpc:call(Node, syn, start, []) || Node <- Nodes],
    [ok = rpc:call(Node, syn, set_event_handler, [syn_test_event_handler_resolution]) || Node <- Nodes],
    [ok = rpc:call(Node, syn, add_node_to_scopes, [[scope_all, ScopeOwn]]) || Node <- Nodes],
    [syn_test_suite_helper:assert_scope_subcluster(registry, Node, Scope, Nodes -- [Node])
        || Node <- Nodes, Scope <- [scope_all, scope_own]],

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% the event handler of the node keeps the process with keepthis, the one of the scope the one with scope_keepthis
    TestPid = self(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    MetaOn1 = {recipient, TestPid, keepthis},
    MetaOn2 = {recipient, TestPid, scope_keepthis},
    lists:foreach(fun(Scope) ->
        ok = rpc:call(SlaveNode1, syn, register, [Scope, "conflict", PidOn1, MetaOn1]),
        syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
        ok = rpc:call(SlaveNode2, syn, register, [Scope, "conflict", PidOn2, MetaOn2])
    end, [scope_all, scope_own]),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    lists:foreach(fun(Node) ->
        syn_test_suite_helper:assert_wait(
            {PidOn1, MetaOn1},
            fun() -> rpc:call(Node, syn, lookup, [scope_all, "conflict"]) end
        ),
        syn_test_suite_helper:assert_wait(
            {PidOn2, MetaOn2},
            fun() -> rpc:call(Node, syn, lookup, [scope_own, "conflict"]) end
        ),
        1 = rpc:call(Node, syn, registry_count, [scope_all]),
        1 = rpc:call(Node, syn, registry_count, [scope_own])
    end, Nodes).

three_nodes_update(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all, scope_bc]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all, scope_bc]]),

    %% start processes
    Pid = syn_test_suite_helper:start_process(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),

    %% init
    TestPid = self(),
    LocalNode = node(),

    %% register
    ok = syn:register(scope_all, "my-proc", Pid, {recipient, TestPid, 10}),

    %% re-register with same data
    ok = syn:register(scope_all, "my-proc", Pid, {recipient, TestPid, 10}),
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "my-proc", Pid, {recipient, TestPid, 10}]),

    %% the registration reaches every node before the handlers are set, so that they only get what comes after
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 10}},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "my-proc"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 10}},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "my-proc"]) end
    ),

    %% add custom handler for resolution (using method call)
    syn:set_event_handler(syn_test_event_handler_callbacks),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_callbacks]),
    rpc:call(SlaveNode2, syn, set_event_handler, [syn_test_event_handler_callbacks]),

    %% errors
    {error, undefined} = syn:update_registry(scope_all, "unknown", fun(_IPid, ExistingMeta) -> ExistingMeta end),

    %% throw in calling process
    {'EXIT', {test_error, _Stacktrace}} = (catch syn:update_registry(scope_all, "my-proc", fun(_IPid, _IMeta) ->
        error(test_error)
    end)),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 10}},
        fun() -> syn:lookup(scope_all, "my-proc") end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 10}},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "my-proc"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 10}},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "my-proc"]) end
    ),

    %% update
    {ok, {Pid, {recipient, TestPid, 20}}} = syn:update_registry(scope_all, "my-proc", fun(IPid, {recipient, TestPid0, Count}) ->
        IPid = Pid,
        {recipient, TestPid0, Count * 2}
    end),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> syn:lookup(scope_all, "my-proc") end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "my-proc"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "my-proc"]) end
    ),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_registry_process_updated, LocalNode, scope_all, "my-proc", Pid, 20, normal},
        {on_registry_process_updated, SlaveNode1, scope_all, "my-proc", Pid, 20, normal},
        {on_registry_process_updated, SlaveNode2, scope_all, "my-proc", Pid, 20, normal},
        {on_registry_process_updated, LocalNode, scope_all, "my-proc", Pid, 10, 20, normal},
        {on_registry_process_updated, SlaveNode1, scope_all, "my-proc", Pid, 10, 20, normal},
        {on_registry_process_updated, SlaveNode2, scope_all, "my-proc", Pid, 10, 20, normal}
    ]),

    %% update with same data
    {ok, {Pid, {recipient, TestPid, 20}}} = syn:update_registry(scope_all, "my-proc", fun(IPid, {recipient, TestPid0, Count}) ->
        IPid = Pid,
        {recipient, TestPid0, Count}
    end),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> syn:lookup(scope_all, "my-proc") end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "my-proc"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "my-proc"]) end
    ),

    %% check no callbacks called
    timer:sleep(100),
    syn_test_suite_helper:assert_empty_queue(),

    %% register on remote
    ok = syn:register(scope_all, "my-proc-on-1", PidOn1, {recipient, TestPid, 1000}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "my-proc-on-1", PidOn1, 1000, normal},
        {on_process_registered, SlaveNode1, scope_all, "my-proc-on-1", PidOn1, 1000, normal},
        {on_process_registered, SlaveNode2, scope_all, "my-proc-on-1", PidOn1, 1000, normal}
    ]),

    %% update on remote
    {ok, {PidOn1, {recipient, TestPid, 1001}}} = syn:update_registry(scope_all, "my-proc-on-1", fun(_IPid, {recipient, TestPid0, Count}) ->
        {recipient, TestPid0, Count + 1}
    end),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, 1001}},
        fun() -> syn:lookup(scope_all, "my-proc-on-1") end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, 1001}},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "my-proc-on-1"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, 1001}},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "my-proc-on-1"]) end
    ),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_registry_process_updated, LocalNode, scope_all, "my-proc-on-1", PidOn1, 1001, normal},
        {on_registry_process_updated, SlaveNode1, scope_all, "my-proc-on-1", PidOn1, 1001, normal},
        {on_registry_process_updated, SlaveNode2, scope_all, "my-proc-on-1", PidOn1, 1001, normal},
        {on_registry_process_updated, LocalNode, scope_all, "my-proc-on-1", PidOn1, 1000, 1001, normal},
        {on_registry_process_updated, SlaveNode1, scope_all, "my-proc-on-1", PidOn1, 1000, 1001, normal},
        {on_registry_process_updated, SlaveNode2, scope_all, "my-proc-on-1", PidOn1, 1000, 1001, normal}
    ]).

three_nodes_ack_sync_ordered_delivery(Config) ->
    %% Issue #87. Everything a scope process sends to another node goes through its sender process, ack_sync included:
    %% Erlang only keeps the order of messages from the same process, and a sync_register that arrived before the
    %% ack_sync would be dropped, as its node isn't known yet, leaving stale data. The test traces the sender during
    %% discovery and checks that the ack_sync goes through it.

    %% get slave
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),

    %% start syn on both nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = syn:add_node_to_scopes([scope_order]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_order]]),

    %% wait for initial discovery
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_order, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry,SlaveNode1, scope_order, [node()]),

    %% disconnect
    syn_test_suite_helper:disconnect_node(SlaveNode1),
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_order, []),

    %% get our local sender_pid from scope state
    State = sys:get_state(syn_registry_scope_order),
    SenderPid = State#state.sender_pid,

    %% trace receives on our sender_loop
    erlang:trace(SenderPid, true, ['receive']),

    %% reconnect - triggers discover/ack_sync exchange
    syn_test_suite_helper:connect_node(SlaveNode1),
    syn_test_suite_helper:assert_scope_subcluster(registry,node(), scope_order, [SlaveNode1]),

    %% the sender got the ack_sync to send, so it goes out in order with the sync_register and sync_unregister messages
    true = check_trace_for_ack_sync_via_sender(),

    %% stop tracing after the check: the node can show up in the subcluster
    %% before the sender has received the queued ack_sync
    erlang:trace(SenderPid, false, ['receive']).

three_nodes_ack_sync_reconciles_registry_snapshot(Config) ->
    %% ack_sync contains a full snapshot for the remote node at its FIFO point.
    %% Entries for that remote node that are absent from the snapshot must be
    %% removed, otherwise a sync_register that raced with scope DOWN can leave
    %% a stale remote pid behind.

    LocalNode = node(),
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),

    ok = syn:start(),
    syn:set_event_handler(syn_test_event_handler_callbacks),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = syn:add_node_to_scopes([scope_reconcile]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_reconcile]]),

    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_reconcile, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_reconcile, [node()]),

    %% the slave replies to discovery with its own ack_sync, which would wipe the entry injected below
    %% if it got here after it. A registration on the slave goes out right behind it through the same
    %% sender, so once we see it here we're good.
    %% The snapshot below doesn't include this entry, so reconciliation has to remove it.
    StalePid = syn_test_suite_helper:start_process(SlaveNode1),
    StaleMeta = {recipient, self(), stale_meta},
    ok = rpc:call(SlaveNode1, syn, register, [scope_reconcile, "stale-remote", StalePid, StaleMeta]),
    syn_test_suite_helper:assert_wait(
        {StalePid, StaleMeta},
        fun() -> syn:lookup(scope_reconcile, "stale-remote") end
    ),

    FreshPid = syn_test_suite_helper:start_process(SlaveNode1),
    FreshMeta = {recipient, self(), fresh_meta},
    RemoteSnapshot = [{"fresh-remote", FreshPid, FreshMeta, 2}],

    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_reconcile]),
    true = is_pid(RemoteScopePid),
    syn_registry_scope_reconcile ! {'3.5', ack_sync, RemoteScopePid, RemoteSnapshot},

    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> syn:lookup(scope_reconcile, "stale-remote") end
    ),
    syn_test_suite_helper:assert_wait(
        {FreshPid, FreshMeta},
        fun() -> syn:lookup(scope_reconcile, "fresh-remote") end
    ),
    syn_test_suite_helper:assert_wait(
        1,
        fun() -> syn:registry_count(scope_reconcile, SlaveNode1) end
    ),
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_reconcile, "stale-remote", StalePid, stale_meta, normal},
        {on_process_unregistered, LocalNode, scope_reconcile, "stale-remote", StalePid, stale_meta,
            {syn_remote_scope_node_up, scope_reconcile, SlaveNode1}},
        {on_process_registered, LocalNode, scope_reconcile, "fresh-remote", FreshPid, fresh_meta,
            {syn_remote_scope_node_up, scope_reconcile, SlaveNode1}}
    ]).

three_nodes_ack_sync_reconciles_large_snapshot(Config) ->
    %% Reconciliation checks every entry already held for the remote node against the
    %% names in the incoming snapshot. A list based membership test makes that check
    %% quadratic, which blocks the scope process (and every registration on this node) when
    %% an ack_sync comes in while we still hold that peer's entries, e.g. when a node that
    %% connects during scope startup gets discovered twice.
    %% The cost is asserted in reductions so that the bound does not depend on the machine.

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),

    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = syn:add_node_to_scopes([scope_reconcile_large]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_reconcile_large]]),

    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_reconcile_large, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_reconcile_large, [node()]),

    EntryCount = 10000,
    %% every name is held by its own process, the way a registry of this size looks in practice.
    %% Putting all the names on one pid would instead measure the per pid ets bag, which is a
    %% different cost and not the one under test here.
    %% They are all linked to a single owner on the slave, so killing the owner kills them all.
    TestPid = self(),
    OwnerPid = syn_test_suite_helper:start_process(SlaveNode1, fun() ->
        Pids = [spawn_link(fun syn_test_suite_helper:process_main/0) || _ <- lists:seq(0, EntryCount)],
        TestPid ! {entry_pids, self(), Pids},
        syn_test_suite_helper:process_main()
    end),
    try
        [StalePid | EntryPids] = receive
            {entry_pids, OwnerPid, Pids} -> Pids
        after 5000 ->
            ct:fail("entry processes were not started on ~p", [SlaveNode1])
        end,

        %% the slave replies to discovery with its own (empty) ack_sync, which would wipe the entries
        %% added below if it got here after them. A register on the slave goes out right behind it
        %% through the same sender, so once we see it here we're good.
        %% The snapshot below doesn't include this name, so reconciliation has to remove it.
        ok = rpc:call(SlaveNode1, syn, register, [scope_reconcile_large, "stale-remote", StalePid, stale_meta]),
        syn_test_suite_helper:assert_wait(
            {StalePid, stale_meta},
            fun() -> syn:lookup(scope_reconcile_large, "stale-remote") end
        ),

        Entries = lists:zip([{name, I} || I <- lists:seq(1, EntryCount)], EntryPids),
        lists:foreach(fun({Name, Pid}) ->
            add_to_local_table(scope_reconcile_large, Name, Pid, meta, 1, undefined)
        end, Entries),

        %% the last entry carries a new meta, so that waiting for it means the whole snapshot was applied
        {LastName, LastPid} = lists:last(Entries),
        Snapshot = [{Name, Pid, meta, 2} || {Name, Pid} <- lists:droplast(Entries)]
            ++ [{LastName, LastPid, applied_meta, 2}],

        RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_reconcile_large]),
        true = is_pid(RemoteScopePid),
        ScopePid = whereis(syn_registry_scope_reconcile_large),
        {reductions, ReductionsBefore} = erlang:process_info(ScopePid, reductions),

        ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},

        syn_test_suite_helper:assert_wait(
            {LastPid, applied_meta},
            fun() -> syn:lookup(scope_reconcile_large, LastName) end
        ),
        {reductions, ReductionsAfter} = erlang:process_info(ScopePid, reductions),
        Reductions = ReductionsAfter - ReductionsBefore,
        ct:pal("reconciled and applied a snapshot of ~p entries in ~p reductions", [EntryCount, Reductions]),

        %% the stale entry is gone and nothing else was dropped
        undefined = syn:lookup(scope_reconcile_large, "stale-remote"),
        EntryCount = syn:registry_count(scope_reconcile_large, SlaveNode1),

        %% applying the snapshot is a few dozen reductions per entry, a quadratic reconciliation
        %% adds about EntryCount / 2 per entry: keep EntryCount well above 2x the bound or this
        %% stops catching it
        case Reductions < EntryCount * 200 of
            true -> ok;
            false -> ct:fail("reconciliation took ~p reductions for ~p entries", [Reductions, EntryCount])
        end
    after
        syn_test_suite_helper:kill_process(OwnerPid)
    end.

three_nodes_stale_snapshot_does_not_undo_remote_register(Config) ->
    %% registering a process that lives on the slave returns once our scope has applied it, after
    %% an older snapshot from the slave still sitting in its queue, so that snapshot can't undo it

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),

    %% hold the slave's snapshot back in this node's scope mailbox, then register
    {RemoteScopePid, Snapshot} = get_remote_snapshot(SlaveNode1, syn_registry_scope_stale),
    ok = sys:suspend(ScopePid),
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:register(scope_stale, "proc", Pid, meta) end),

    %% the slave has it, the call waits for our scope
    wait_for_message_queue_len(ScopePid, 2),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    {Pid, meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]),
    undefined = syn:lookup(scope_stale, "proc"),
    ok = sys:resume(ScopePid),

    ok = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    {Pid, meta} = syn:lookup(scope_stale, "proc"),
    {Pid, meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]).

three_nodes_stale_snapshot_does_not_undo_remote_update(Config) ->
    %% updating the meta of a process that lives on the slave returns once our scope has applied it, after
    %% an older snapshot from the slave still sitting in its queue, so that snapshot can't put the old meta back

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    ok = syn:register(scope_stale, "proc", Pid, meta),
    {Pid, meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]),

    %% hold the slave's snapshot back in our scope's queue, then update
    {RemoteScopePid, Snapshot} = get_remote_snapshot(SlaveNode1, syn_registry_scope_stale),
    [{"proc", Pid, meta, _}] = Snapshot,
    ok = sys:suspend(ScopePid),
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},
    CallRef = syn_test_suite_helper:run_async(fun() ->
        syn:update_registry(scope_stale, "proc", fun(_, meta) -> new_meta end)
    end),
    wait_for_message_queue_len(ScopePid, 2),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    ok = sys:resume(ScopePid),

    {ok, {Pid, new_meta}} = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    {Pid, new_meta} = syn:lookup(scope_stale, "proc"),
    {Pid, new_meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]).

three_nodes_stale_snapshot_does_not_undo_remote_unregister(Config) ->
    %% unregistering a process that lives on the slave returns once our scope has applied it, after
    %% an older snapshot from the slave still sitting in its queue, so that snapshot can't bring it back

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    ok = syn:register(scope_stale, "proc", Pid, meta),

    %% hold the slave's snapshot back in our scope's queue, then unregister
    {RemoteScopePid, Snapshot} = get_remote_snapshot(SlaveNode1, syn_registry_scope_stale),
    [{"proc", Pid, meta, _}] = Snapshot,
    ok = sys:suspend(ScopePid),
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:unregister(scope_stale, "proc") end),
    wait_for_message_queue_len(ScopePid, 2),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    ok = sys:resume(ScopePid),

    ok = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    undefined = syn:lookup(scope_stale, "proc"),
    undefined = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]).

three_nodes_late_unregister_does_not_undo_remote_register(Config) ->
    %% the slave unregisters its process and we register it again right after: the slave sends the result of our
    %% registration after the unregister it sent before, so the unregister reaches our scope first and can't remove it

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    ok = syn:register(scope_stale, "proc", Pid, meta),

    %% the slave's sender holds its unregister, then the registration's broadcast to the other nodes and its result
    %% for us
    SlaveScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_stale]),
    Sender = (rpc:call(SlaveNode1, sys, get_state, [SlaveScopePid]))#state.sender_pid,
    Resume = syn_test_suite_helper:pause_process(Sender),
    ok = rpc:call(SlaveNode1, syn, unregister, [scope_stale, "proc"]),
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:register(scope_stale, "proc", Pid, new_meta) end),
    wait_for_message_queue_len(Sender, 3),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    Resume(),

    ok = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    {Pid, new_meta} = syn:lookup(scope_stale, "proc"),
    {Pid, new_meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]).

three_nodes_scope_down_does_not_undo_remote_register(Config) ->
    %% the scope process of the slave restarts while ours is busy, and we register a process of the slave:
    %% the old scope's DOWN, and the new one's snapshot sent before our call, are in our queue before the
    %% registration, so they can't remove it

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),

    %% restart the slave's scope process, its new one discovers us
    ok = sys:suspend(ScopePid),
    OldRemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_stale]),
    syn_test_suite_helper:kill_process(OldRemoteScopePid),
    wait_for_message_queue_len(ScopePid, 2),
    %% and sends us its snapshot, without the name
    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_stale]),
    RemoteScopePid ! {'3.5', discover, ScopePid},
    wait_for_message_queue_len(ScopePid, 3),
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:register(scope_stale, "proc", Pid, meta) end),
    wait_for_message_queue_len(ScopePid, 4),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    ok = sys:resume(ScopePid),

    ok = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    {Pid, meta} = syn:lookup(scope_stale, "proc"),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_stale, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_stale, [node()]),
    {Pid, meta} = syn:lookup(scope_stale, "proc"),
    {Pid, meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]).

three_nodes_crossed_remote_registers_resolve_conflict(Config) ->
    %% we register a name for a process of the slave while the slave registers it for one of ours:
    %% both nodes see the conflict and resolve it, and the call of the process that is not kept
    %% returns race_condition

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),
    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_stale]),

    LocalPid = syn_test_suite_helper:start_process(),
    RemotePid = syn_test_suite_helper:start_process(SlaveNode1),

    %% both calls wait in the queue of the other node's scope
    ok = sys:suspend(ScopePid),
    ok = sys:suspend(RemoteScopePid),
    LocalCallRef = syn_test_suite_helper:run_async(fun() ->
        syn:register(scope_stale, "proc", RemotePid, local_call)
    end),
    RemoteCallRef = syn_test_suite_helper:run_async(SlaveNode1, fun() ->
        syn:register(scope_stale, "proc", LocalPid, remote_call)
    end),
    wait_for_message_queue_len(ScopePid, 1),
    wait_for_message_queue_len(RemoteScopePid, 1),
    ok = sys:resume(ScopePid),
    ok = sys:resume(RemoteScopePid),

    {KeptPid, KeptMeta, DiscardedPid} = case {
        syn_test_suite_helper:wait_async(LocalCallRef),
        syn_test_suite_helper:wait_async(RemoteCallRef)
    } of
        {ok, {error, race_condition}} -> {RemotePid, local_call, LocalPid};
        {{error, race_condition}, ok} -> {LocalPid, remote_call, RemotePid}
    end,
    syn_test_suite_helper:assert_wait(
        {KeptPid, KeptMeta},
        fun() -> syn:lookup(scope_stale, "proc") end
    ),
    syn_test_suite_helper:assert_wait(
        {KeptPid, KeptMeta},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]) end
    ),
    %% killed by the default resolution
    syn_test_suite_helper:assert_wait(
        false,
        fun() -> rpc:call(node(DiscardedPid), erlang, is_process_alive, [DiscardedPid]) end
    ).

three_nodes_remote_register_from_scope_process(Config) ->
    %% code running in our scope process, like a callback, can't wait for that process to apply the result of
    %% a call for a process of the slave: the slave replies to it right away, and our scope process applies
    %% the result after everything the slave sent it before

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    TestPid = self(),

    %% the result is applied once the scope process is done with the callback
    _ = sys:replace_state(ScopePid, fun(State) ->
        Result = syn:register(scope_stale, "proc", Pid, meta),
        TestPid ! {registered, Result, syn:lookup(scope_stale, "proc")},
        State
    end),
    {ok, undefined} = receive {registered, Registered, LookupInCallback} -> {Registered, LookupInCallback} end,
    syn_test_suite_helper:assert_wait(
        {Pid, meta},
        fun() -> syn:lookup(scope_stale, "proc") end
    ),
    {Pid, meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]),

    %% an older snapshot of the slave waits in the queue of our scope process, then it unregisters
    {RemoteScopePid, Snapshot} = get_remote_snapshot(SlaveNode1, syn_registry_scope_stale),
    ok = sys:suspend(ScopePid),
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},
    _ = sys:replace_state(ScopePid, fun(State) ->
        TestPid ! {unregistered, syn:unregister(scope_stale, "proc")},
        State
    end),
    ok = receive {unregistered, Unregistered} -> Unregistered end,
    wait_for_message_queue_len(ScopePid, 2),
    ok = sys:resume(ScopePid),
    _ = sys:get_state(ScopePid),
    undefined = syn:lookup(scope_stale, "proc"),
    undefined = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]).

three_nodes_remote_register_from_another_scope_process(Config) ->
    %% code running in a scope process, like a callback of our pg scope, can't wait for another scope process
    %% either: the slave replies to it right away, also when our registry scope process is busy

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),
    PgScopePid = whereis(syn_pg_scope_stale),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    TestPid = self(),
    ok = sys:suspend(ScopePid),
    _ = sys:replace_state(PgScopePid, fun(State) ->
        TestPid ! {registered, syn:register(scope_stale, "proc", Pid, meta)},
        State
    end),
    ok = receive {registered, Registered} -> Registered end,
    ok = sys:resume(ScopePid),
    syn_test_suite_helper:assert_wait(
        {Pid, meta},
        fun() -> syn:lookup(scope_stale, "proc") end
    ),
    {Pid, meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]).

three_nodes_remote_register_with_undiscovered_node(Config) ->
    %% the slave gets our call before discovering us, and we haven't discovered it either: it sends us its data
    %% before the result, as for a discover, so we already have the registration when the call returns

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),
    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_stale]),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),

    %% the scope processes forget each other
    forget_scope(SlaveNode1, RemoteScopePid, node()),
    forget_scope(node(), ScopePid, SlaveNode1),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_stale, []),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_stale, []),

    ok = syn:register(scope_stale, "proc", Pid, meta),
    {Pid, meta} = syn:lookup(scope_stale, "proc"),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_stale, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_stale, [node()]),
    {Pid, meta} = rpc:call(SlaveNode1, syn, lookup, [scope_stale, "proc"]).

three_nodes_remote_register_from_hidden_node(_Config) ->
    %% a hidden node takes no part in syncing: its call for a process of ours works, but the two nodes don't take each
    %% other in, so neither shows what the other registers

    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope_hidden]),
    {PeerPid, HiddenNode} = start_hidden_node(syn_hidden_registry, scope_hidden),
    try
        Pid = syn_test_suite_helper:start_process(),
        ok = rpc:call(HiddenNode, syn, register, [scope_hidden, "proc", Pid, meta]),
        {Pid, meta} = syn:lookup(scope_hidden, "proc"),
        HiddenPid = syn_test_suite_helper:start_process(HiddenNode),
        ok = rpc:call(HiddenNode, syn, register, [scope_hidden, "hidden-proc", HiddenPid, meta]),
        [] = syn:subcluster_nodes(registry, scope_hidden),
        [] = rpc:call(HiddenNode, syn, subcluster_nodes, [registry, scope_hidden]),
        undefined = rpc:call(HiddenNode, syn, lookup, [scope_hidden, "proc"]),
        undefined = syn:lookup(scope_hidden, "hidden-proc")
    after
        peer:stop(PeerPid)
    end.

three_nodes_remote_register_loses_conflict_resolved_elsewhere(Config) ->
    %% slave 1 registers the name for us on its process while slave 2 registers it on its own: slave 2 resolves
    %% the conflict and its result reaches us before the reply of slave 1, which then unregisters its process.
    %% Like every other node, we keep the more recent registration, and the call returns race_condition

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all]]),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode2, scope_all, [node(), SlaveNode1]),
    ScopePid = whereis(syn_registry_scope_all),
    RemoteScopePid1 = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_all]),
    RemoteScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_all]),

    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),

    %% the resolution of slave 2, the reply of slave 1, and the unregister of its process, in this order
    ok = sys:suspend(ScopePid),
    Later = erlang:system_time() + erlang:convert_time_unit(60, second, native),
    ScopePid ! {'3.5', sync_register, RemoteScopePid2, "proc", PidOn2, on_2, Later, syn_conflict_resolution},
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:register(scope_all, "proc", PidOn1, on_1) end),
    wait_for_message_queue_len(ScopePid, 2),
    ScopePid ! {'3.5', sync_unregister, RemoteScopePid1, "proc", PidOn1, on_1, syn_conflict_resolution},
    ok = sys:resume(ScopePid),

    {error, race_condition} = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    {PidOn2, on_2} = syn:lookup(scope_all, "proc").

three_nodes_ignored_registration_shown_when_newer_one_goes(Config) ->
    %% we have the name on a process of slave 2 with a time from a clock ahead of slave 1's, and slave 1
    %% registers it on its process: we keep that registration aside, and show it once slave 2 drops its own

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    ScopePid = start_scope_all(SlaveNode1, SlaveNode2),
    RemoteScopePid1 = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_all]),
    RemoteScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_all]),

    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    ScopePid ! {'3.5', sync_register, RemoteScopePid2, "proc", PidOn2, on_2, later_time(), normal},
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc", PidOn1, on_1]),
    wait_for_registry_entry(SlaveNode2, scope_all, "proc", PidOn1),
    {PidOn2, on_2} = syn:lookup(scope_all, "proc"),

    ScopePid ! {'3.5', sync_unregister, RemoteScopePid2, "proc", PidOn2, on_2, normal},
    _ = sys:get_state(ScopePid),
    {PidOn1, on_1} = syn:lookup(scope_all, "proc"),

    %% same with registrations at the same time
    {_, _, _, Time, _, _} = get_registry_entry_with_mref(node(), scope_all, "proc"),
    OtherPidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    ScopePid ! {'3.5', sync_register, RemoteScopePid2, "proc-same-time", OtherPidOn2, on_2, Time, normal},
    ScopePid ! {'3.5', sync_register, RemoteScopePid1, "proc-same-time", PidOn1, on_1, Time, normal},
    _ = sys:get_state(ScopePid),
    {OtherPidOn2, on_2} = syn:lookup(scope_all, "proc-same-time"),
    ScopePid ! {'3.5', sync_unregister, RemoteScopePid2, "proc-same-time", OtherPidOn2, on_2, normal},
    _ = sys:get_state(ScopePid),
    {PidOn1, on_1} = syn:lookup(scope_all, "proc-same-time").

three_nodes_kept_aside_registration_dropped_by_its_node(Config) ->
    %% a registration we keep aside goes when its node unregisters it, sends us a snapshot without it,
    %% or goes down: it doesn't come back when the name's other process goes

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    ScopePid = start_scope_all(SlaveNode1, SlaveNode2),
    RemoteScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_all]),
    RemoteScopePid1 = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_all]),

    PidsOn1 = [syn_test_suite_helper:start_process(SlaveNode1) || _ <- lists:seq(1, 3)],
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    Names = ["proc-unregistered", "proc-not-in-snapshot", "proc-node-down"],
    lists:foreach(fun({Name, PidOn1}) ->
        ScopePid ! {'3.5', sync_register, RemoteScopePid2, Name, PidOn2, on_2, later_time(), normal},
        ok = rpc:call(SlaveNode1, syn, register, [scope_all, Name, PidOn1, on_1]),
        wait_for_registry_entry(SlaveNode2, scope_all, Name, PidOn1)
    end, lists:zip(Names, PidsOn1)),

    %% unregistered by slave 1
    ok = rpc:call(SlaveNode1, syn, unregister, [scope_all, "proc-unregistered"]),
    wait_for_registry_entry(SlaveNode2, scope_all, "proc-unregistered", undefined),
    ScopePid ! {'3.5', sync_unregister, RemoteScopePid2, "proc-unregistered", PidOn2, on_2, normal},
    _ = sys:get_state(ScopePid),
    undefined = syn:lookup(scope_all, "proc-unregistered"),

    %% not in a snapshot of slave 1
    {_, Snapshot} = get_remote_snapshot(SlaveNode1, syn_registry_scope_all),
    ScopePid ! {'3.5', ack_sync, RemoteScopePid1, lists:keydelete("proc-not-in-snapshot", 1, Snapshot)},
    ScopePid ! {'3.5', sync_unregister, RemoteScopePid2, "proc-not-in-snapshot", PidOn2, on_2, normal},
    _ = sys:get_state(ScopePid),
    undefined = syn:lookup(scope_all, "proc-not-in-snapshot"),

    %% slave 1 goes down
    syn_test_suite_helper:disconnect_node(SlaveNode1),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_all, [SlaveNode2]),
    ScopePid ! {'3.5', sync_unregister, RemoteScopePid2, "proc-node-down", PidOn2, on_2, normal},
    _ = sys:get_state(ScopePid),
    undefined = syn:lookup(scope_all, "proc-node-down"),

    %% reconnect for the next tests
    true = syn_test_suite_helper:connect_node(SlaveNode1),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]).

three_nodes_registration_set_aside_takes_over_with_reason(Config) ->
    %% we show the name on a process of slave 2 and keep the one of slave 1 aside: when the one of slave 2 goes, the
    %% callbacks of the one taking its place get the reason it went with

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    ok = application:set_env(syn, event_handler, syn_test_event_handler_callbacks),
    ScopePid = start_scope_all(SlaveNode1, SlaveNode2),
    RemoteScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_all]),
    TestPid = self(),
    LocalNode = node(),
    Meta1 = {recipient, TestPid, on_1},
    Meta2 = {recipient, TestPid, on_2},

    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "proc", PidOn1, Meta1]),
    wait_for_registry_entry(node(), scope_all, "proc", PidOn1),
    ScopePid ! {'3.5', sync_register, RemoteScopePid2, "proc", PidOn2, Meta2, later_time(), normal},
    _ = sys:get_state(ScopePid),
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, LocalNode, scope_all, "proc", PidOn1, on_1, normal},
        {on_process_unregistered, LocalNode, scope_all, "proc", PidOn1, on_1, normal},
        {on_process_registered, LocalNode, scope_all, "proc", PidOn2, on_2, normal}
    ]),

    %% the process of slave 2 dies
    ScopePid ! {'3.5', sync_unregister, RemoteScopePid2, "proc", PidOn2, Meta2, killed},
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "proc", PidOn2, on_2, killed},
        {on_process_registered, LocalNode, scope_all, "proc", PidOn1, on_1, killed}
    ]),

    %% slave 2 goes down
    ScopePid ! {'3.5', sync_register, RemoteScopePid2, "proc", PidOn2, Meta2, later_time(), normal},
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "proc", PidOn1, on_1, normal},
        {on_process_registered, LocalNode, scope_all, "proc", PidOn2, on_2, normal}
    ]),
    syn_test_suite_helper:disconnect_node(SlaveNode2),
    NodeDown = {syn_remote_scope_node_down, scope_all, SlaveNode2},
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, LocalNode, scope_all, "proc", PidOn2, on_2, NodeDown},
        {on_process_registered, LocalNode, scope_all, "proc", PidOn1, on_1, NodeDown}
    ]),

    %% reconnect for the next tests
    true = syn_test_suite_helper:connect_node(SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]).

three_nodes_remote_register_while_other_registration_shown(Config) ->
    %% we show the name on a process of slave 2, whose clock is ahead, and register it for a process of slave 1,
    %% which has it free: slave 1 registers it, but we keep showing the one of slave 2, so the call returns
    %% race_condition. Once slave 2 drops its own, we show the one of slave 1

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    ScopePid = start_scope_all(SlaveNode1, SlaveNode2),
    RemoteScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_all]),

    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    ScopePid ! {'3.5', sync_register, RemoteScopePid2, "proc", PidOn2, on_2, later_time(), normal},
    _ = sys:get_state(ScopePid),

    {error, race_condition} = syn:register(scope_all, "proc", PidOn1, on_1),
    {PidOn1, on_1} = rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc"]),
    {PidOn2, on_2} = syn:lookup(scope_all, "proc"),

    ScopePid ! {'3.5', sync_unregister, RemoteScopePid2, "proc", PidOn2, on_2, normal},
    _ = sys:get_state(ScopePid),
    {PidOn1, on_1} = syn:lookup(scope_all, "proc").

three_nodes_resolution_kills_process_with_two_names(Config) ->
    %% a process registered under two names loses a conflict on one of them: the default resolver kills it, and it
    %% goes from the other name with its exit reason

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    [ok = rpc:call(Node, application, set_env, [syn, event_handler, syn_test_event_handler_callbacks])
        || Node <- [node(), SlaveNode1, SlaveNode2]],
    start_scope_all(SlaveNode1, SlaveNode2),
    RemoteScopePid1 = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_all]),
    RemoteScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_all]),
    TestPid = self(),
    LocalNode = node(),

    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    MetaX = {recipient, TestPid, x_1},
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "x", PidOn1, MetaX]),
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, "y", PidOn1, {recipient, TestPid, y_1}]),
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, Node, scope_all, Name, PidOn1, AdditionalMeta, normal}
        || Node <- [LocalNode, SlaveNode1, SlaveNode2], {Name, AdditionalMeta} <- [{"x", x_1}, {"y", y_1}]
    ]),

    %% slave 1 hears of a newer registration of "x" by slave 2
    RemoteScopePid1 ! {'3.5', sync_register, RemoteScopePid2, "x", PidOn2, {recipient, TestPid, x_2}, later_time(), normal},

    KillReason = {syn_resolve_kill, "x", MetaX},
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, SlaveNode1, scope_all, "x", PidOn1, x_1, syn_conflict_resolution},
        {on_process_registered, SlaveNode1, scope_all, "x", PidOn2, x_2, syn_conflict_resolution},
        {on_process_unregistered, SlaveNode1, scope_all, "y", PidOn1, y_1, KillReason},
        {on_process_unregistered, LocalNode, scope_all, "x", PidOn1, x_1, syn_conflict_resolution},
        {on_process_unregistered, LocalNode, scope_all, "y", PidOn1, y_1, KillReason},
        {on_process_unregistered, SlaveNode2, scope_all, "x", PidOn1, x_1, syn_conflict_resolution},
        {on_process_unregistered, SlaveNode2, scope_all, "y", PidOn1, y_1, KillReason}
    ]),
    false = rpc:call(SlaveNode1, erlang, is_process_alive, [PidOn1]).

three_nodes_clock_going_backwards(Config) ->
    %% times come from the clock of each node, which can step backwards: what a node sends about
    %% its own processes is applied in the order it arrives, whatever the time

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),
    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_stale]),

    OldPid = syn_test_suite_helper:start_process(SlaveNode1),
    NewPid = syn_test_suite_helper:start_process(SlaveNode1),

    %% a snapshot with the name on another process, with an older time
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, [{"proc", OldPid, old, 200}]},
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, [{"proc", NewPid, new, 100}]},
    _ = sys:get_state(ScopePid),
    {NewPid, new} = syn:lookup(scope_stale, "proc"),

    %% an update of the same process, with an older time
    ScopePid ! {'3.5', sync_register, RemoteScopePid, "proc", NewPid, newer, 50, normal},
    _ = sys:get_state(ScopePid),
    {NewPid, newer} = syn:lookup(scope_stale, "proc").

three_nodes_ack_sync_from_unknown_node_keeps_remote(Config) ->
    %% The local node sees both slaves, which cannot see each other. The name is registered
    %% on slave 1 first and on slave 2 later, so the local node shows the process on slave 2.
    %% The resolver keeps the process on slave 1.
    %%
    %% When the slaves connect, slave 2 handles the ack_sync of slave 1 while slave 1 is not
    %% in its nodes_map yet, and slave 1 handles the snapshot of slave 2 as a known node, as
    %% in a join where slave 1 handles the discover of slave 2 before its own nodeup.
    %% Slave 2 keeps the remote process and tells every node it dropped its own; slave 1,
    %% which keeps its process, sends nothing. The local node shows the process on slave 1.

    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add custom handler for resolution
    syn:set_event_handler(syn_test_event_handler_resolution),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_resolution]),
    rpc:call(SlaveNode2, syn, set_event_handler, [syn_test_event_handler_resolution]),

    %% conflict in a partial netsplit, the process to keep is registered first
    TestPid = self(),
    LocalNode = node(),
    Name = "proc-conflict-ack-sync-keep-remote",
    {PidOn1, PidOn2} = register_conflict_in_partial_netsplit(
        SlaveNode1, SlaveNode2, Name, {recipient, TestPid, keepthis}, {recipient, TestPid, "meta-2"}
    ),
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, SlaveNode1, scope_all, Name, PidOn1, keepthis, normal},
        {on_process_registered, LocalNode, scope_all, Name, PidOn1, keepthis, normal},
        {on_process_registered, SlaveNode2, scope_all, Name, PidOn2, "meta-2", normal},
        {on_process_unregistered, LocalNode, scope_all, Name, PidOn1, keepthis, normal},
        {on_process_registered, LocalNode, scope_all, Name, PidOn2, "meta-2", normal}
    ]),

    %% re-join, slave 2 handles the ack_sync of slave 1 first
    join_with_ack_sync_first(SlaveNode2, SlaveNode1, Name),

    %% check callbacks
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, SlaveNode2, scope_all, Name, PidOn2, "meta-2", syn_conflict_resolution},
        {on_process_registered, SlaveNode2, scope_all, Name, PidOn1, keepthis, syn_conflict_resolution},
        {on_process_unregistered, LocalNode, scope_all, Name, PidOn2, "meta-2", syn_conflict_resolution},
        {on_process_registered, LocalNode, scope_all, Name, PidOn1, keepthis, syn_conflict_resolution}
    ]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, keepthis}},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, Name]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, keepthis}},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, Name]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, keepthis}},
        fun() -> syn:lookup(scope_all, Name) end
    ).

three_nodes_ack_sync_from_unknown_node_resolution_reaches_peer(Config) ->
    %% Slave 1 adds a scope in which slave 2 already holds a name, and registers the same
    %% name before slave 2 answers its discover. Slave 1 then handles the ack_sync of slave 2
    %% while slave 2 is not in its nodes_map, and sends slave 2 its own data before resolving.
    %% The resolver keeps the later registration, slave 1's: slave 2 drops its process. The
    %% slaves stay connected, so no nodeup follows. Both slaves must end with the same
    %% process and the same time.

    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn on slaves
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% register on slave 2, then suspend its scope process
    Name = "proc-conflict-ack-sync-resolution",
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_bc]]),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    ok = rpc:call(SlaveNode2, syn, register, [scope_bc, Name, PidOn2, "meta-2"]),
    ScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_bc]),
    ok = sys:suspend(ScopePid2),

    %% add the scope on slave 1, its discover waits in the queue of slave 2
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_bc]]),
    wait_for_message_queue_len(ScopePid2, 1),

    %% register on slave 1 later, then let slave 2 answer the discover
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    syn_test_suite_helper:wait_clock_after(SlaveNode1, SlaveNode2),
    ok = rpc:call(SlaveNode1, syn, register, [scope_bc, Name, PidOn1, "meta-1"]),
    ok = sys:resume(ScopePid2),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {PidOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_bc, Name]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, "meta-1"},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_bc, Name]) end
    ),

    %% same entry on both slaves, time included
    syn_test_suite_helper:assert_wait(
        ok,
        fun() ->
            Entries = [get_registry_entry(Node, scope_bc, Name) || Node <- [SlaveNode1, SlaveNode2]],
            case lists:usort(Entries) of
                [{Name, PidOn1, "meta-1", _Time}] -> ok;
                _ -> Entries
            end
        end
    ).

three_nodes_resolver_keeps_neither_while_process_dies(Config) ->
    %% the resolver keeps neither process, and the process on slave 1 dies after slave 1 sent its list
    %% but before it reads the list of slave 2: slave 1 must not keep the process of slave 2,
    %% since slave 2 has already dropped the name

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_resolution]),
    rpc:call(SlaveNode2, syn, set_event_handler, [syn_test_event_handler_resolution]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_bc]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_bc]]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode2, scope_bc, [SlaveNode1]),
    ScopePid1 = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_bc]),
    ScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_bc]),

    %% split the slaves and register the same name on both sides
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_bc, []),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode2, scope_bc, []),
    TestPid = self(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    ok = rpc:call(SlaveNode1, syn, register, [scope_bc, "proc", PidOn1, {recipient, TestPid, crash}]),
    ok = rpc:call(SlaveNode2, syn, register, [scope_bc, "proc", PidOn2, {recipient, TestPid, crash}]),
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, SlaveNode1, scope_bc, "proc", PidOn1, crash, normal},
        {on_process_registered, SlaveNode2, scope_bc, "proc", PidOn2, crash, normal}
    ]),

    %% hold both scope processes with empty queues, then reconnect
    _ = sys:get_state(ScopePid1),
    _ = sys:get_state(ScopePid2),
    ok = sys:suspend(ScopePid1),
    ok = sys:suspend(ScopePid2),
    true = rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    wait_for_message_queue_len(ScopePid1, 1),
    wait_for_message_queue_len(ScopePid2, 1),

    %% slave 2 handles its nodeup and sends its discover, which waits behind the nodeup of slave 1
    ok = sys:resume(ScopePid2),
    wait_for_message_queue_len(ScopePid1, 2),

    %% the process on slave 1 dies, slave 1 handles that after it has answered the discover
    syn_test_suite_helper:kill_process(PidOn1),
    wait_for_message_queue_len(ScopePid1, 3),
    ok = sys:resume(ScopePid1),

    %% slave 2 shows the process of slave 1, which is still registered there, until slave 1 drops it
    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, SlaveNode1, scope_bc, "proc", PidOn1, crash, killed},
        {on_process_registered, SlaveNode1, scope_bc, "proc", PidOn2, crash, {syn_remote_scope_node_up, scope_bc, SlaveNode2}},
        {on_process_unregistered, SlaveNode1, scope_bc, "proc", PidOn2, crash, syn_conflict_resolution},
        {on_process_unregistered, SlaveNode2, scope_bc, "proc", PidOn2, crash, syn_conflict_resolution},
        {on_process_registered, SlaveNode2, scope_bc, "proc", PidOn1, crash, syn_conflict_resolution},
        {on_process_unregistered, SlaveNode2, scope_bc, "proc", PidOn1, crash, killed}
    ]),
    undefined = rpc:call(SlaveNode1, syn, lookup, [scope_bc, "proc"]),
    undefined = rpc:call(SlaveNode2, syn, lookup, [scope_bc, "proc"]).

three_nodes_process_dies_before_sending_its_list(Config) ->
    %% as above, but the process on slave 1 dies before slave 1 sends its list: there is no conflict
    %% for the resolver, and both slaves keep the process of slave 2

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_resolution]),
    rpc:call(SlaveNode2, syn, set_event_handler, [syn_test_event_handler_resolution]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_bc]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_bc]]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode2, scope_bc, [SlaveNode1]),
    ScopePid1 = rpc:call(SlaveNode1, erlang, whereis, [syn_registry_scope_bc]),
    ScopePid2 = rpc:call(SlaveNode2, erlang, whereis, [syn_registry_scope_bc]),

    %% split the slaves and register the same name on both sides
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_bc, []),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode2, scope_bc, []),
    TestPid = self(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    ok = rpc:call(SlaveNode1, syn, register, [scope_bc, "proc", PidOn1, {recipient, TestPid, crash}]),
    ok = rpc:call(SlaveNode2, syn, register, [scope_bc, "proc", PidOn2, {recipient, TestPid, crash}]),
    syn_test_suite_helper:assert_received_messages([
        {on_process_registered, SlaveNode1, scope_bc, "proc", PidOn1, crash, normal},
        {on_process_registered, SlaveNode2, scope_bc, "proc", PidOn2, crash, normal}
    ]),

    %% hold both scope processes with empty queues, then reconnect
    _ = sys:get_state(ScopePid1),
    _ = sys:get_state(ScopePid2),
    ok = sys:suspend(ScopePid1),
    ok = sys:suspend(ScopePid2),
    true = rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    wait_for_message_queue_len(ScopePid1, 1),
    wait_for_message_queue_len(ScopePid2, 1),

    %% the process on slave 1 dies, slave 1 handles that before the discover of slave 2
    syn_test_suite_helper:kill_process(PidOn1),
    wait_for_message_queue_len(ScopePid1, 2),
    ok = sys:resume(ScopePid2),
    wait_for_message_queue_len(ScopePid1, 3),
    ok = sys:resume(ScopePid1),

    syn_test_suite_helper:assert_received_messages([
        {on_process_unregistered, SlaveNode1, scope_bc, "proc", PidOn1, crash, killed},
        {on_process_registered, SlaveNode1, scope_bc, "proc", PidOn2, crash, {syn_remote_scope_node_up, scope_bc, SlaveNode2}}
    ]),
    {PidOn2, {recipient, TestPid, crash}} = rpc:call(SlaveNode1, syn, lookup, [scope_bc, "proc"]),
    {PidOn2, {recipient, TestPid, crash}} = rpc:call(SlaveNode2, syn, lookup, [scope_bc, "proc"]).

three_nodes_resolver_runs_once_on_each_owner(Config) ->
    %% after a net split the conflict gets resolved on the two nodes that run the processes,
    %% once each, and not on the node that sees both of them

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),
    syn:set_event_handler(syn_test_event_handler_resolution),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_resolution]),
    rpc:call(SlaveNode2, syn, set_event_handler, [syn_test_event_handler_resolution]),

    TestPid = self(),
    Meta = {recipient, TestPid, report},
    {_PidOn1, PidOn2} = register_conflict_in_partial_netsplit(SlaveNode1, SlaveNode2, "proc", Meta, Meta),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% the later registration is kept
    syn_test_suite_helper:assert_wait(
        {PidOn2, Meta},
        fun() -> rpc:call(SlaveNode1, syn, lookup, [scope_all, "proc"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn2, Meta},
        fun() -> rpc:call(SlaveNode2, syn, lookup, [scope_all, "proc"]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn2, Meta},
        fun() -> syn:lookup(scope_all, "proc") end
    ),

    [SlaveNode1, SlaveNode2] = lists:sort(receive_resolver_runs(scope_all, "proc")).

four_nodes_concurrency(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),
    SlaveNode3 = proplists:get_value(syn_slave_3, Config),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),
    ok = rpc:call(SlaveNode3, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(SlaveNode3, syn, add_node_to_scopes, [[scope_all]]),

    %% ref
    TestPid = self(),
    Iterations = 250,

    %% concurrent test
    WorkerFun = fun() ->
        lists:foreach(fun(_) ->
            %% start pid
            Pid = syn_test_suite_helper:start_process(),
            RandomMeta = rand:uniform(99999),
            %% loop
            case syn:register(scope_all, <<"concurrent">>, Pid, RandomMeta) of
                ok ->
                    ok;

                {error, taken} ->
                    case syn:unregister(scope_all, <<"concurrent">>) of
                        {error, undefined} ->
                            ok;
                        {error, race_condition} ->
                            ok;
                        ok ->
                            syn:register(scope_all, <<"concurrent">>, Pid, RandomMeta)
                    end
            end,
            %% random kill
            case rand:uniform(10) of
                1 -> exit(Pid, kill);
                _ -> ok
            end,
            %% random sleep
            RndTime = rand:uniform(30),
            timer:sleep(RndTime)
        end, lists:seq(1, Iterations)),
        TestPid ! {done, node()}
    end,

    %% spawn concurrent
    LocalNode = node(),
    spawn(LocalNode, WorkerFun),
    spawn(SlaveNode1, WorkerFun),
    spawn(SlaveNode2, WorkerFun),
    spawn(SlaveNode3, WorkerFun),

    %% wait for workers done: each runs for several seconds, longer than the usual wait for a message
    [receive {done, N} -> ok after 60000 -> ct:fail({worker_not_done, N}) end
        || N <- [LocalNode, SlaveNode1, SlaveNode2, SlaveNode3]],

    %% check results are same across network
    syn_test_suite_helper:assert_wait(
        1,
        fun() ->
            ResultPidLocal = syn:lookup(scope_all, <<"concurrent">>),
            ResultPidOn1 = rpc:call(SlaveNode1, syn, lookup, [scope_all, <<"concurrent">>]),
            ResultPidOn2 = rpc:call(SlaveNode2, syn, lookup, [scope_all, <<"concurrent">>]),
            ResultPidOn3 = rpc:call(SlaveNode3, syn, lookup, [scope_all, <<"concurrent">>]),

            %% if unique set is of 1 element then they all contain the same result
            Ordset = ordsets:from_list([ResultPidLocal, ResultPidOn1, ResultPidOn2, ResultPidOn3]),
            ordsets:size(Ordset)
        end
    ).

%% ===================================================================
%% Internal
%% ===================================================================
check_trace_for_ack_sync_via_sender() ->
    receive
        {trace, _, 'receive', {send_single, _, {'3.5', ack_sync, _, _}, _}} ->
            flush_trace_messages(),
            true;
        {trace, _, 'receive', _} ->
            check_trace_for_ack_sync_via_sender()
    after 2000 ->
        false
    end.

%% the writes that the traced process made to Tables, in order
collect_table_writes(Tables) ->
    receive
        {trace, _, call, {ets, Function, [Table | _]}} ->
            case lists:member(Table, Tables) of
                true -> [{Function, Table} | collect_table_writes(Tables)];
                false -> collect_table_writes(Tables)
            end
    after 0 ->
        []
    end.

flush_trace_messages() ->
    receive
        {trace, _, _, _} -> flush_trace_messages()
    after 100 ->
        ok
    end.

add_to_local_table(Scope, Name, Pid, Meta, Time, MRef) ->
    TableByName = syn_backbone:get_table_name(syn_registry_by_name, Scope),
    TableByPid = syn_backbone:get_table_name(syn_registry_by_pid, Scope),
    syn_registry:add_to_local_table(Name, Pid, Meta, Time, MRef, TableByName, TableByPid).

remove_from_local_table(Scope, Name, Pid) ->
    TableByName = syn_backbone:get_table_name(syn_registry_by_name, Scope),
    TableByPid = syn_backbone:get_table_name(syn_registry_by_pid, Scope),
    syn_registry:remove_from_local_table(Name, Pid, TableByName, TableByPid).

%% the scope process on Node, and the data it would send in an ack_sync right now
get_remote_snapshot(Node, ScopeProcessName) ->
    RemoteScopePid = rpc:call(Node, erlang, whereis, [ScopeProcessName]),
    State = rpc:call(Node, sys, get_state, [RemoteScopePid]),
    {ok, Snapshot} = rpc:call(Node, syn_registry, get_local_data, [State]),
    {RemoteScopePid, Snapshot}.

%% Entry of Name in the registry table of Node, in the format of an ack_sync snapshot.
get_registry_entry(Node, Scope, Name) ->
    TableByName = rpc:call(Node, syn_backbone, get_table_name, [syn_registry_by_name, Scope]),
    case rpc:call(Node, ets, lookup, [TableByName, Name]) of
        [{Name, Pid, Meta, Time, _MRef, _Node}] -> {Name, Pid, Meta, Time};
        [] -> undefined
    end.

%% Add scope_all on the local node and both slaves, disconnect slave 1 from slave 2,
%% then register Name on slave 1 and later on slave 2. The local node sees both
%% registrations and shows the later one.
register_conflict_in_partial_netsplit(SlaveNode1, SlaveNode2, Name, Meta1, Meta2) ->
    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all]]),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode1, scope_all, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(registry, SlaveNode2, scope_all, [node()]),

    %% register on slave 1, then on slave 2
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidOn2 = syn_test_suite_helper:start_process(SlaveNode2),
    ok = rpc:call(SlaveNode1, syn, register, [scope_all, Name, PidOn1, Meta1]),
    syn_test_suite_helper:assert_wait(
        {PidOn1, Meta1},
        fun() -> syn:lookup(scope_all, Name) end
    ),
    syn_test_suite_helper:wait_clock_after(SlaveNode2, SlaveNode1),
    ok = rpc:call(SlaveNode2, syn, register, [scope_all, Name, PidOn2, Meta2]),
    syn_test_suite_helper:assert_wait(
        {PidOn2, Meta2},
        fun() -> syn:lookup(scope_all, Name) end
    ),
    {PidOn1, PidOn2}.

%% Put the snapshot of PeerNode, which holds Name, in the queue of the suspended scope_all
%% registry process of Node, connect the two nodes, then resume the process. Node handles
%% that ack_sync while PeerNode is not in its nodes_map, before the nodeup and the
%% discover of the join. Before the resume, PeerNode handles a discover of Node, so it
%% handles the snapshot of Node as a known node.
join_with_ack_sync_first(Node, PeerNode, Name) ->
    ScopePid = rpc:call(Node, erlang, whereis, [syn_registry_scope_all]),
    {PeerScopePid, PeerSnapshot} = get_remote_snapshot(PeerNode, syn_registry_scope_all),
    true = lists:keymember(Name, 1, PeerSnapshot),
    ok = sys:suspend(ScopePid),
    ScopePid ! {'3.5', ack_sync, PeerScopePid, PeerSnapshot},
    wait_for_message_queue_len(ScopePid, 1),
    true = rpc:call(PeerNode, syn_test_suite_helper, connect_node, [Node]),
    syn_test_suite_helper:assert_cluster(Node, [node(), PeerNode]),
    PeerScopePid ! {'3.5', discover, ScopePid},
    syn_test_suite_helper:assert_scope_subcluster(registry, PeerNode, scope_all, [node(), Node]),
    ok = sys:resume(ScopePid).

%% the resolver keeps neither process: each slave drops its own and shows the other one until that one goes too;
%% this node shows the process of slave 1 for a moment only if slave 2 drops its own first
assert_keep_neither_callbacks(SlaveNode1, SlaveNode2, Scope, Name, PidOn1, Meta1, PidOn2, Meta2) ->
    LocalNode = node(),
    Slaves = [
        {on_process_unregistered, SlaveNode1, Scope, Name, PidOn1, Meta1, syn_conflict_resolution},
        {on_process_registered, SlaveNode1, Scope, Name, PidOn2, Meta2, syn_conflict_resolution},
        {on_process_unregistered, SlaveNode1, Scope, Name, PidOn2, Meta2, syn_conflict_resolution},
        {on_process_unregistered, SlaveNode2, Scope, Name, PidOn2, Meta2, syn_conflict_resolution},
        {on_process_registered, SlaveNode2, Scope, Name, PidOn1, Meta1, syn_conflict_resolution},
        {on_process_unregistered, SlaveNode2, Scope, Name, PidOn1, Meta1, syn_conflict_resolution}
    ],
    syn_test_suite_helper:assert_received_messages_one_of([
        [{on_process_unregistered, LocalNode, Scope, Name, PidOn2, Meta2, syn_conflict_resolution} | Slaves],
        [
            {on_process_unregistered, LocalNode, Scope, Name, PidOn2, Meta2, syn_conflict_resolution},
            {on_process_registered, LocalNode, Scope, Name, PidOn1, Meta1, syn_conflict_resolution},
            {on_process_unregistered, LocalNode, Scope, Name, PidOn1, Meta1, syn_conflict_resolution}
            | Slaves
        ]
    ]).

%% starts a hidden node with syn and Scope on it, connected to this node only
start_hidden_node(Name, Scope) ->
    {ok, PeerPid, Node} = peer:start(#{
        name => Name,
        args => ["-hidden", "-connect_all", "false", "-kernel", "dist_auto_connect", "never"],
        connection => 0
    }),
    ok = rpc:call(Node, code, add_pathsa, [code:get_path()]),
    true = net_kernel:connect_node(Node),
    false = lists:member(Node, nodes()),
    ok = rpc:call(Node, syn, start, []),
    ok = rpc:call(Node, syn, add_node_to_scopes, [[Scope]]),
    {PeerPid, Node}.

%% the scope process ScopePid of Node stops knowing the one of OtherNode, as if it had never discovered it
forget_scope(Node, ScopePid, OtherNode) ->
    rpc:call(Node, sys, replace_state, [ScopePid, fun(#state{nodes_map = NodesMap} = State) ->
        {_, MRef} = maps:get(OtherNode, NodesMap),
        erlang:demonitor(MRef, [flush]),
        State#state{nodes_map = maps:remove(OtherNode, NodesMap)}
    end]),
    ok.

%% start syn and add scope_all on this node and on Node1 and Node2, returns the scope process of this node
start_scope_all(Node1, Node2) ->
    ok = syn:start(),
    ok = rpc:call(Node1, syn, start, []),
    ok = rpc:call(Node2, syn, start, []),
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(Node1, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(Node2, syn, add_node_to_scopes, [[scope_all]]),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_all, [Node1, Node2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, Node1, scope_all, [node(), Node2]),
    syn_test_suite_helper:assert_scope_subcluster(registry, Node2, scope_all, [node(), Node1]),
    whereis(syn_registry_scope_all).

get_registry_entry_with_mref(Node, Scope, Name) ->
    TableByName = rpc:call(Node, syn_backbone, get_table_name, [syn_registry_by_name, Scope]),
    [Entry] = rpc:call(Node, ets, lookup, [TableByName, Name]),
    Entry.

%% a time from a clock ahead of the others
later_time() ->
    erlang:system_time() + erlang:convert_time_unit(60, second, native).

wait_for_registry_entry(Node, Scope, Name, undefined) ->
    syn_test_suite_helper:assert_wait(
        undefined,
        fun() -> rpc:call(Node, syn, lookup, [Scope, Name]) end
    );
wait_for_registry_entry(Node, Scope, Name, Pid) ->
    syn_test_suite_helper:assert_wait(
        Pid,
        fun() ->
            case rpc:call(Node, syn, lookup, [Scope, Name]) of
                {Pid, _} -> Pid;
                Other -> Other
            end
        end
    ).

%% start syn and add scope_stale on this node and on Node, returns the scope process of this node
start_scope_stale(Node) ->
    ok = syn:start(),
    ok = rpc:call(Node, syn, start, []),
    ok = syn:add_node_to_scopes([scope_stale]),
    ok = rpc:call(Node, syn, add_node_to_scopes, [[scope_stale]]),
    syn_test_suite_helper:assert_scope_subcluster(registry, node(), scope_stale, [Node]),
    syn_test_suite_helper:assert_scope_subcluster(registry, Node, scope_stale, [node()]),
    whereis(syn_registry_scope_stale).

%% the nodes the resolver ran on for Name, until it hasn't run for a second
receive_resolver_runs(Scope, Name) ->
    receive
        {resolve_registry_conflict, Node, Scope, Name} -> [Node | receive_resolver_runs(Scope, Name)]
    after 1000 ->
        []
    end.

wait_for_message_queue_len(Pid, Len) ->
    syn_test_suite_helper:assert_wait(
        {message_queue_len, Len},
        fun() -> rpc:call(node(Pid), erlang, process_info, [Pid, message_queue_len]) end
    ).
