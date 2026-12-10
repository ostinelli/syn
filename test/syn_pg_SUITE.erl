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
-module(syn_pg_SUITE).

%% callbacks
-export([all/0]).
-export([init_per_suite/1, end_per_suite/1]).
-export([groups/0, init_per_group/2, end_per_group/2]).
-export([init_per_testcase/2, end_per_testcase/2]).

%% tests
-export([
    one_node_strict_mode/1,
    one_node_group_names_when_distribution_starts/1,
    one_node_joined_groups_and_group_entries/1
]).
-export([
    two_nodes_member_count/1,
    two_nodes_group_names_are_not_patterns/1,
    two_nodes_group_names_that_compare_equal/1,
    two_nodes_group_names_through_sync_restart_and_node_down/1
]).
-export([
    three_nodes_discover/1,
    three_nodes_join_leave_and_monitor/1,
    three_nodes_join_filter_unknown_node/1,
    three_nodes_cluster_changes/1,
    three_nodes_custom_event_handler_joined_left/1,
    three_nodes_scope_event_handler/1,
    three_nodes_publish/1,
    three_nodes_multi_call/1,
    three_nodes_group_names/1,
    three_nodes_member_and_update/1,
    three_nodes_ack_sync_reconciles_pg_snapshot/1,
    three_nodes_ack_sync_reconciles_large_pg_snapshot/1,
    three_nodes_stale_snapshot_does_not_undo_remote_join/1,
    three_nodes_stale_snapshot_does_not_undo_remote_leave/1,
    three_nodes_late_leave_does_not_undo_remote_join/1,
    three_nodes_scope_down_does_not_undo_remote_join/1,
    three_nodes_remote_join_from_scope_process/1,
    three_nodes_remote_join_from_another_scope_process/1,
    three_nodes_remote_join_with_undiscovered_node/1,
    three_nodes_remote_join_from_hidden_node/1,
    three_nodes_clock_going_backwards/1
]).
-export([
    four_nodes_concurrency/1
]).

%% internals
-export([
    subscriber_loop/2,
    recipient_loop/0,
    group_names_when_distribution_starts/0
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
        {group, one_node_pg},
        {group, two_nodes_pg},
        {group, three_nodes_pg},
        {group, four_nodes_pg}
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
        {one_node_pg, [shuffle], [
            one_node_strict_mode,
            one_node_group_names_when_distribution_starts,
            one_node_joined_groups_and_group_entries
        ]},
        {two_nodes_pg, [shuffle], [
            two_nodes_member_count,
            two_nodes_group_names_are_not_patterns,
            two_nodes_group_names_that_compare_equal,
            two_nodes_group_names_through_sync_restart_and_node_down
        ]},
        {three_nodes_pg, [shuffle], [
            three_nodes_discover,
            three_nodes_join_leave_and_monitor,
            three_nodes_join_filter_unknown_node,
            three_nodes_cluster_changes,
            three_nodes_custom_event_handler_joined_left,
            three_nodes_scope_event_handler,
            three_nodes_publish,
            three_nodes_multi_call,
            three_nodes_group_names,
            three_nodes_member_and_update,
            three_nodes_ack_sync_reconciles_pg_snapshot,
            three_nodes_ack_sync_reconciles_large_pg_snapshot,
            three_nodes_stale_snapshot_does_not_undo_remote_join,
            three_nodes_stale_snapshot_does_not_undo_remote_leave,
            three_nodes_late_leave_does_not_undo_remote_join,
            three_nodes_scope_down_does_not_undo_remote_join,
            three_nodes_remote_join_from_scope_process,
            three_nodes_remote_join_from_another_scope_process,
            three_nodes_remote_join_with_undiscovered_node,
            three_nodes_remote_join_from_hidden_node,
            three_nodes_clock_going_backwards
        ]},
        {four_nodes_pg, [shuffle], [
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
init_per_group(two_nodes_pg, Config) ->
    do_init_per_scope(two_nodes_pg, 2, Config);
init_per_group(three_nodes_pg, Config) ->
    do_init_per_scope(three_nodes_pg, 3, Config);
init_per_group(four_nodes_pg, Config) ->
    do_init_per_scope(four_nodes_pg, 4, Config);
init_per_group(_GroupName, Config) ->
    Config.

do_init_per_scope(TestGroup, Count, Config) ->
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
end_per_group(two_nodes_pg, Config) ->
    syn_test_suite_helper:end_cluster(2, Config);
end_per_group(three_nodes_pg, Config) ->
    syn_test_suite_helper:end_cluster(3, Config);
end_per_group(four_nodes_pg, Config) ->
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
one_node_strict_mode(_Config) ->
    %% start syn
    ok = syn:start(),
    syn:add_node_to_scopes([scope]),

    %% strict mode enabled
    application:set_env(syn, strict_mode, true),

    %% start process
    Pid = syn_test_suite_helper:start_process(),
    {error, not_self} = syn:join(scope, "strict", Pid, metadata),

    Self = self(),
    ok = syn:join(scope, "strict", Self, metadata),
    ok = syn:join(scope, "strict", Self, new_metadata),
    [{Self, new_metadata}] = syn:members(scope, "strict"),
    ok = syn:join(scope, "strict", Self),
    [{Self, undefined}] = syn:members(scope, "strict"),
    ok = syn:leave(scope, "strict", Self).

one_node_joined_groups_and_group_entries(_Config) ->
    %% joined_groups/2 returns the groups a process is in, with its metadata in each. group_entries/1 returns every
    %% member of every group in the Scope. Both must handle tricky group names correctly: names that are == but not
    %% =:= (1 and 1.0), and names that a match spec would read as a pattern ('_', '$1', maps).

    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope, scope_other]),
    Pid = syn_test_suite_helper:start_process(),
    PidOther = syn_test_suite_helper:start_process(),
    {'EXIT', {{invalid_scope, scope_unknown}, _}} = (catch syn:joined_groups(scope_unknown, Pid)),
    {'EXIT', {{invalid_scope, scope_unknown}, _}} = (catch syn:group_entries(scope_unknown)),
    [] = syn:joined_groups(scope, Pid),
    [] = syn:group_entries(scope),

    Groups = [{<<"my group">>, meta}, {1, integer}, {1.0, float}, {'_', underscore}, {'$1', variable},
        {{'_', a}, tuple}, {#{a => 1}, map}, {#{a => 1, b => 2}, superset_map}, {['$$', 2.0], list}],
    [ok = syn:join(scope, GroupName, Pid, Meta) || {GroupName, Meta} <- Groups],
    ok = syn:join(scope, <<"my group">>, PidOther, other),
    ok = syn:join(scope_other, <<"other scope">>, Pid, other),
    true = lists:sort(Groups) =:= lists:sort(syn:joined_groups(scope, Pid)),
    [{<<"my group">>, other}] = syn:joined_groups(scope, PidOther),
    [{<<"other scope">>, other}] = syn:joined_groups(scope_other, Pid),
    true = lists:sort([{<<"my group">>, PidOther, other} | [{GroupName, Pid, Meta} || {GroupName, Meta} <- Groups]])
        =:= lists:sort(syn:group_entries(scope)),
    [{<<"other scope">>, Pid, other}] = syn:group_entries(scope_other),

    %% joining again replaces the metadata, and leaving a group removes it from the results
    ok = syn:join(scope, 1, Pid, new_integer),
    ok = syn:leave(scope, 1.0, Pid),
    ok = syn:leave(scope, '_', Pid),
    Groups1 = [{1, new_integer} | Groups -- [{1, integer}, {1.0, float}, {'_', underscore}]],
    true = lists:sort(Groups1) =:= lists:sort(syn:joined_groups(scope, Pid)),
    true = lists:sort([{<<"my group">>, PidOther, other} | [{GroupName, Pid, Meta} || {GroupName, Meta} <- Groups1]])
        =:= lists:sort(syn:group_entries(scope)),

    %% once Syn has processed a process's exit, the process is in no group
    syn_test_suite_helper:kill_process(Pid),
    syn_test_suite_helper:assert_wait([], fun() -> syn:joined_groups(scope, Pid) end),
    [{<<"my group">>, PidOther, other}] = syn:group_entries(scope).

one_node_group_names_when_distribution_starts(_Config) ->
    %% A node that starts without a name takes one when distribution starts, and the pids, references and ports
    %% it made show the new name from then on. The groups whose names hold them are the same groups after that.

    {ok, Peer, _} = peer:start_link(#{connection => standard_io}),
    ok = peer:call(Peer, code, add_paths, [code:get_path()]),
    ok = peer:call(Peer, ?MODULE, group_names_when_distribution_starts, []),
    peer:stop(Peer).

group_names_when_distribution_starts() ->
    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope]),
    Pid = syn_test_suite_helper:start_process(),
    Ref = make_ref(),
    GroupNames = [
        {owner, Pid}, #{owner => Pid}, #{Pid => Ref}, {owner, Pid, 1.5}, ['_', Ref], {'$1', [Pid | Ref]},
        fun() -> Pid end, {owner, fun() -> {Pid, Ref, 1.5} end}
    ],
    [ok = syn:join(scope, GroupName, Pid, meta) || GroupName <- GroupNames],

    nonode@nohost = node(),
    {ok, _} = net_kernel:start([syn_pg_distribution_starts, shortnames]),
    true = node() =/= nonode@nohost,
    true = node(Pid) =:= node(),

    lists:foreach(fun(GroupName) ->
        {GroupName, true} = {GroupName, syn:is_member(scope, GroupName, Pid)},
        {GroupName, [{Pid, meta}]} = {GroupName, syn:members(scope, GroupName)},
        {GroupName, {Pid, meta}} = {GroupName, syn:member(scope, GroupName, Pid)},
        {GroupName, true} = {GroupName, lists:member(GroupName, syn:group_names(scope))},
        %% joining again is the same membership
        {GroupName, ok} = {GroupName, syn:join(scope, GroupName, Pid, meta)},
        {GroupName, 1} = {GroupName, syn:member_count(scope, GroupName)}
    end, GroupNames),
    true = length(GroupNames) =:= syn:group_count(scope),
    [ok = syn:leave(scope, GroupName, Pid) || GroupName <- GroupNames],
    0 = syn:group_count(scope),
    ok.

two_nodes_member_count(Config) ->
    %% get slave
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),

    %% check
    0 = syn:member_count(scope_all, "one"),
    0 = syn:member_count(scope_all, "one", node()),
    0 = syn:member_count(scope_all, "one", SlaveNode1),
    0 = syn:local_member_count(scope_all, "one"),
    0 = rpc:call(SlaveNode1, syn, member_count, [scope_all, "one"]),
    0 = rpc:call(SlaveNode1, syn, member_count, [scope_all, "one", node()]),
    0 = rpc:call(SlaveNode1, syn, member_count, [scope_all, "one", SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, local_member_count, [scope_all, "one"]),

    %% start processes
    Pid = syn_test_suite_helper:start_process(),
    Pid2 = syn_test_suite_helper:start_process(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),

    %% join
    ok = syn:join(scope_all, "one", Pid),
    ok = syn:join(scope_all, "one", Pid2),
    ok = syn:join(scope_all, "one", PidOn1),

    %% check
    3 = syn:member_count(scope_all, "one"),
    2 = syn:member_count(scope_all, "one", node()),
    1 = syn:member_count(scope_all, "one", SlaveNode1),
    2 = syn:local_member_count(scope_all, "one"),
    3 = rpc:call(SlaveNode1, syn, member_count, [scope_all, "one"]),
    2 = rpc:call(SlaveNode1, syn, member_count, [scope_all, "one", node()]),
    1 = rpc:call(SlaveNode1, syn, member_count, [scope_all, "one", SlaveNode1]),
    1 = rpc:call(SlaveNode1, syn, local_member_count, [scope_all, "one"]).

two_nodes_group_names_are_not_patterns(Config) ->
    %% A group name is any term, including the ones that a match spec reads as a pattern: '_', '$1' and maps.
    %% Each of them is a group of its own, and asking for it returns its members only.

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),

    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),

    Pid = syn_test_suite_helper:start_process(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    ok = syn:join(scope_all, {a, b}, Pid, meta),
    ok = syn:join(scope_all, #{k => 1, j => 2}, Pid, meta),
    ok = syn:join(scope_all, plain, PidOn1, meta),

    %% no group has these names
    Closure = fun(Term) -> fun() -> Term end end,
    PatternNames = [
        '_', '$1', '$2', '$3', '$_', '$$', {'$1', b}, {'_', b}, {'$2', b}, ['_'], #{}, #{k => 1}, #{k => '_', j => 2},
        fun erlang:node/0, [a, 1.5], #{1.5 => a}, {b, [#{}]},
        %% two funs that compare equal, and names shaped like the ones that the tables keep
        Closure(1), Closure(1.0), 0.5, {0.5, plain}, {0.5, f, <<1.5/float>>}, {0.5, a, <<"_">>}, {0.5, m, []}
    ],
    lists:foreach(fun(Node) ->
        lists:foreach(fun(GroupName) ->
            syn_test_suite_helper:assert_wait(
                {GroupName, []},
                fun() -> {GroupName, rpc:call(Node, syn, members, [scope_all, GroupName])} end
            ),
            {GroupName, undefined} = {GroupName, rpc:call(Node, syn, member, [scope_all, GroupName, Pid])},
            {GroupName, false} = {GroupName, rpc:call(Node, syn, is_member, [scope_all, GroupName, Pid])},
            {GroupName, 0} = {GroupName, rpc:call(Node, syn, member_count, [scope_all, GroupName])},
            {GroupName, 0} = {GroupName, rpc:call(Node, syn, member_count, [scope_all, GroupName, node()])},
            {GroupName, []} = {GroupName, rpc:call(Node, syn, local_members, [scope_all, GroupName])},
            {GroupName, 0} = {GroupName, rpc:call(Node, syn, local_member_count, [scope_all, GroupName])},
            {GroupName, {ok, 0}} = {GroupName, rpc:call(Node, syn, publish, [scope_all, GroupName, message])},
            {GroupName, {ok, 0}} = {GroupName, rpc:call(Node, syn, local_publish, [scope_all, GroupName, message])},
            {GroupName, {[], []}} = {GroupName, rpc:call(Node, syn, multi_call, [scope_all, GroupName, message, 100])},
            {GroupName, {error, not_in_group}} = {GroupName, rpc:call(Node, syn, leave, [scope_all, GroupName, Pid])}
        end, PatternNames)
    end, [node(), SlaveNode1]),

    %% they are groups like any other
    PatternPid = syn_test_suite_helper:start_process(),
    PatternPidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    lists:foreach(fun(GroupName) ->
        ok = syn:join(scope_all, GroupName, PatternPid, {meta, GroupName}),
        ok = syn:join(scope_all, GroupName, PatternPidOn1, {meta_on_1, GroupName})
    end, PatternNames),

    %% as the keys of a map, which tells apart the names that a sort takes for equal
    AllNames = maps:from_keys([{a, b}, #{k => 1, j => 2}, plain | PatternNames], []),
    lists:foreach(fun(Node) ->
        lists:foreach(fun(GroupName) ->
            syn_test_suite_helper:assert_wait(
                {GroupName, lists:sort([{PatternPid, {meta, GroupName}}, {PatternPidOn1, {meta_on_1, GroupName}}])},
                fun() -> {GroupName, lists:sort(rpc:call(Node, syn, members, [scope_all, GroupName]))} end
            ),
            {GroupName, {PatternPid, {meta, GroupName}}} =
                {GroupName, rpc:call(Node, syn, member, [scope_all, GroupName, PatternPid])},
            {GroupName, 2} = {GroupName, rpc:call(Node, syn, member_count, [scope_all, GroupName])},
            {GroupName, 1} = {GroupName, rpc:call(Node, syn, member_count, [scope_all, GroupName, SlaveNode1])},
            LocalMember = case Node of
                SlaveNode1 -> {PatternPidOn1, {meta_on_1, GroupName}};
                _ -> {PatternPid, {meta, GroupName}}
            end,
            {GroupName, [LocalMember]} = {GroupName, rpc:call(Node, syn, local_members, [scope_all, GroupName])},
            {GroupName, 1} = {GroupName, rpc:call(Node, syn, local_member_count, [scope_all, GroupName])}
        end, PatternNames),
        GroupNames = rpc:call(Node, syn, group_names, [scope_all]),
        true = AllNames =:= maps:from_keys(GroupNames, []),
        true = map_size(AllNames) =:= length(GroupNames),
        true = map_size(AllNames) =:= rpc:call(Node, syn, group_count, [scope_all]),
        [{Pid, meta}] = rpc:call(Node, syn, members, [scope_all, {a, b}]),
        [{Pid, meta}] = rpc:call(Node, syn, members, [scope_all, #{k => 1, j => 2}]),
        [{PidOn1, meta}] = rpc:call(Node, syn, members, [scope_all, plain])
    end, [node(), SlaveNode1]),

    %% neither are the node and the process asked for
    lists:foreach(fun(NotANode) ->
        {NotANode, 0} = {NotANode, syn:member_count(scope_all, plain, NotANode)},
        {NotANode, 0} = {NotANode, syn:group_count(scope_all, NotANode)},
        {NotANode, []} = {NotANode, syn:group_names(scope_all, NotANode)}
    end, ['_', '$1', '$2', 'not@anode']),
    lists:foreach(fun(NotAPid) ->
        {NotAPid, {'EXIT', {function_clause, _}}} = {NotAPid, catch syn:member(scope_all, plain, NotAPid)}
    end, ['_', '$2', '$3']),

    %% leaving one leaves the others
    ok = syn:leave(scope_all, '_', PatternPid),
    ok = syn:leave(scope_all, #{}, PatternPid),
    lists:foreach(fun(Node) ->
        syn_test_suite_helper:assert_wait(
            [{PatternPidOn1, {meta_on_1, '_'}}],
            fun() -> rpc:call(Node, syn, members, [scope_all, '_']) end
        ),
        syn_test_suite_helper:assert_wait(
            [{PatternPidOn1, {meta_on_1, #{}}}],
            fun() -> rpc:call(Node, syn, members, [scope_all, #{}]) end
        ),
        {PatternPid, {meta, '$1'}} = rpc:call(Node, syn, member, [scope_all, '$1', PatternPid]),
        MapName = #{k => 1},
        {PatternPid, {meta, MapName}} = rpc:call(Node, syn, member, [scope_all, MapName, PatternPid]),
        [{Pid, meta}] = rpc:call(Node, syn, members, [scope_all, {a, b}]),
        [{Pid, meta}] = rpc:call(Node, syn, members, [scope_all, #{k => 1, j => 2}])
    end, [node(), SlaveNode1]),

    %% a process that dies leaves them all
    syn_test_suite_helper:kill_process(PatternPid),
    syn_test_suite_helper:kill_process(PatternPidOn1),
    lists:foreach(fun(Node) ->
        syn_test_suite_helper:assert_wait(
            lists:sort([{a, b}, #{k => 1, j => 2}, plain]),
            fun() -> lists:sort(rpc:call(Node, syn, group_names, [scope_all])) end
        )
    end, [node(), SlaveNode1]).

two_nodes_group_names_that_compare_equal(Config) ->
    %% Two names are the same group only when they match: 1 and 1.0 compare equal, and are two groups.

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),

    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),

    Pid = syn_test_suite_helper:start_process(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    Nodes = [node(), SlaveNode1],

    %% the same process in both
    ok = syn:join(scope_all, 1, Pid, int_meta),
    ok = syn:join(scope_all, 1.0, Pid, float_meta),
    ok = syn:join(scope_all, {group, 2.0}, Pid, same_meta),
    ok = syn:join(scope_all, {group, 2}, Pid, same_meta),
    %% a process in each
    ok = syn:join(scope_all, 1.0, PidOn1, float_meta_on_1),
    ok = syn:join(scope_all, [3, 4.0], PidOn1, list_meta_on_1),

    lists:foreach(fun(Node) ->
        syn_test_suite_helper:assert_wait(
            [{Pid, int_meta}],
            fun() -> rpc:call(Node, syn, members, [scope_all, 1]) end
        ),
        syn_test_suite_helper:assert_wait(
            lists:sort([{Pid, float_meta}, {PidOn1, float_meta_on_1}]),
            fun() -> lists:sort(rpc:call(Node, syn, members, [scope_all, 1.0])) end
        ),
        syn_test_suite_helper:assert_wait(
            [{PidOn1, list_meta_on_1}],
            fun() -> rpc:call(Node, syn, members, [scope_all, [3, 4.0]]) end
        ),
        [] = rpc:call(Node, syn, members, [scope_all, [3.0, 4]]),
        [] = rpc:call(Node, syn, members, [scope_all, [3, 4]]),
        {Pid, int_meta} = rpc:call(Node, syn, member, [scope_all, 1, Pid]),
        {Pid, float_meta} = rpc:call(Node, syn, member, [scope_all, 1.0, Pid]),
        true = rpc:call(Node, syn, is_member, [scope_all, 1, Pid]),
        true = rpc:call(Node, syn, is_member, [scope_all, 1.0, Pid]),
        false = rpc:call(Node, syn, is_member, [scope_all, 1, PidOn1]),
        true = rpc:call(Node, syn, is_member, [scope_all, 1.0, PidOn1]),
        undefined = rpc:call(Node, syn, member, [scope_all, 1, PidOn1]),
        1 = rpc:call(Node, syn, member_count, [scope_all, 1]),
        2 = rpc:call(Node, syn, member_count, [scope_all, 1.0]),
        [{Pid, same_meta}] = rpc:call(Node, syn, members, [scope_all, {group, 2}]),
        [{Pid, same_meta}] = rpc:call(Node, syn, members, [scope_all, {group, 2.0}]),
        %% group names are compared as they are, not after a sort that takes 1 and 1.0 for one
        GroupNames = rpc:call(Node, syn, group_names, [scope_all]),
        5 = length(GroupNames),
        5 = rpc:call(Node, syn, group_count, [scope_all]),
        lists:foreach(fun(GroupName) ->
            [GroupName] = [G || G <- GroupNames, G =:= GroupName]
        end, [1, 1.0, {group, 2}, {group, 2.0}, [3, 4.0]]),
        4 = rpc:call(Node, syn, group_count, [scope_all, node()]),
        2 = rpc:call(Node, syn, group_count, [scope_all, SlaveNode1])
    end, Nodes),
    true = syn:is_local_member(scope_all, 1, Pid),
    false = syn:is_local_member(scope_all, 1, PidOn1),

    %% an update in one doesn't touch the other
    {ok, {Pid, new_float_meta}} = syn:update_member(scope_all, 1.0, Pid, fun(float_meta) -> new_float_meta end),
    {error, undefined} = syn:update_member(scope_all, 1, PidOn1, fun(Meta) -> Meta end),
    lists:foreach(fun(Node) ->
        syn_test_suite_helper:assert_wait(
            {Pid, new_float_meta},
            fun() -> rpc:call(Node, syn, member, [scope_all, 1.0, Pid]) end
        ),
        {Pid, int_meta} = rpc:call(Node, syn, member, [scope_all, 1, Pid])
    end, Nodes),

    %% leaving one leaves the other
    {error, not_in_group} = syn:leave(scope_all, 1, PidOn1),
    ok = syn:leave(scope_all, 1.0, Pid),
    ok = syn:leave(scope_all, {group, 2}, Pid),
    lists:foreach(fun(Node) ->
        syn_test_suite_helper:assert_wait(
            [{PidOn1, float_meta_on_1}],
            fun() -> rpc:call(Node, syn, members, [scope_all, 1.0]) end
        ),
        syn_test_suite_helper:assert_wait(
            [],
            fun() -> rpc:call(Node, syn, members, [scope_all, {group, 2}]) end
        ),
        [{Pid, int_meta}] = rpc:call(Node, syn, members, [scope_all, 1]),
        [{Pid, same_meta}] = rpc:call(Node, syn, members, [scope_all, {group, 2.0}])
    end, Nodes),

    %% a process that dies leaves both
    ok = syn:join(scope_all, 1.0, Pid, float_meta),
    syn_test_suite_helper:kill_process(Pid),
    lists:foreach(fun(Node) ->
        syn_test_suite_helper:assert_wait(
            [],
            fun() -> rpc:call(Node, syn, members, [scope_all, 1]) end
        ),
        syn_test_suite_helper:assert_wait(
            [{PidOn1, float_meta_on_1}],
            fun() -> rpc:call(Node, syn, members, [scope_all, 1.0]) end
        ),
        syn_test_suite_helper:assert_wait(
            2,
            fun() -> rpc:call(Node, syn, group_count, [scope_all]) end
        )
    end, Nodes).

two_nodes_group_names_through_sync_restart_and_node_down(Config) ->
    %% Group names that are kept in the tables in another form than their own are the names that a node gets with
    %% a sync, that a restarted scope process finds, and that the callbacks are called with.

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    Nodes = [node(), SlaveNode1],
    TestPid = self(),
    Names = ['_', {'$1', b}, #{k => 1}, #{}, 1.0, 1, {a, [2.5]}, fun erlang:node/0, plain],
    AssertReceived = fun(Messages) ->
        lists:foreach(fun(Message) ->
            receive Message -> ok after 5000 -> ct:fail("Missing message: ~p", [Message]) end
        end, Messages)
    end,
    AssertMembers = fun(Pid) ->
        lists:foreach(fun(Node) ->
            lists:foreach(fun(Name) ->
                syn_test_suite_helper:assert_wait(
                    {Name, [{Pid, {recipient, TestPid, Name}}]},
                    fun() -> {Name, rpc:call(Node, syn, members, [scope_all, Name])} end
                )
            end, Names),
            true = length(Names) =:= rpc:call(Node, syn, group_count, [scope_all]),
            true = lists:all(fun(Name) -> lists:member(Name, Names) end, rpc:call(Node, syn, group_names, [scope_all]))
        end, Nodes)
    end,

    [ok = rpc:call(Node, syn, start, []) || Node <- Nodes],
    [ok = rpc:call(Node, syn, set_event_handler, [syn_test_event_handler_callbacks]) || Node <- Nodes],

    %% the slave gets to the scope after the joins: it gets the groups with the sync
    ok = syn:add_node_to_scopes([scope_all]),
    Pid = syn_test_suite_helper:start_process(),
    [ok = syn:join(scope_all, Name, Pid, {recipient, TestPid, Name}) || Name <- Names],
    AssertReceived([{on_process_joined, node(), scope_all, Name, Pid, Name, normal} || Name <- Names]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),
    AssertReceived([
        {on_process_joined, SlaveNode1, scope_all, Name, Pid, Name, {syn_remote_scope_node_up, scope_all, node()}}
        || Name <- Names
    ]),
    AssertMembers(Pid),

    %% the scope process restarts: it finds the groups of its node, and monitors the process again
    ScopePid = whereis(syn_pg_scope_all),
    syn_test_suite_helper:kill_process(ScopePid),
    syn_test_suite_helper:assert_wait(
        true,
        fun() -> is_pid(whereis(syn_pg_scope_all)) andalso whereis(syn_pg_scope_all) =/= ScopePid end
    ),
    syn_test_suite_helper:assert_scope_subcluster(pg, node(), scope_all, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg, SlaveNode1, scope_all, [node()]),
    AssertMembers(Pid),
    syn_test_suite_helper:kill_process(Pid),
    AssertReceived([{on_process_left, Node, scope_all, Name, Pid, Name, killed} || Node <- Nodes, Name <- Names]),
    [syn_test_suite_helper:assert_wait(0, fun() -> rpc:call(Node, syn, group_count, [scope_all]) end) || Node <- Nodes],

    %% the node of the process goes: the groups go with it
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    [ok = syn:join(scope_all, Name, PidOn1, {recipient, TestPid, Name}) || Name <- Names],
    AssertMembers(PidOn1),
    ok = rpc:call(SlaveNode1, syn, stop, []),
    AssertReceived([
        {on_process_left, node(), scope_all, Name, PidOn1, Name, {syn_remote_scope_node_down, scope_all, SlaveNode1}}
        || Name <- Names
    ]),
    syn_test_suite_helper:assert_wait(0, fun() -> syn:group_count(scope_all) end).

three_nodes_discover(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_ab]),
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_ab, scope_bc, scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_bc, scope_c, scope_all]]),

    %% subcluster_nodes should return invalid errors
    {'EXIT', {{invalid_scope, custom_abcdef}, _}} = (catch syn_registry:subcluster_nodes(custom_abcdef)),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_bc, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_c, []),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% disconnect node 2 (node 1 can still see node 2)
    syn_test_suite_helper:disconnect_node(SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_all, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_all, [node(), SlaveNode2]),

    %% reconnect node 2
    syn_test_suite_helper:connect_node(SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_bc, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_c, []),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% crash scope processes
    rpc:call(SlaveNode2, syn_test_suite_helper, kill_process, [syn_registry_scope_bc]),
    rpc:call(SlaveNode2, syn_test_suite_helper, wait_process_name_ready, [syn_registry_scope_bc]),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_bc, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_c, []),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% crash scope supervisors on local
    syn_test_suite_helper:kill_scope_supervisors(),
    syn_test_suite_helper:wait_process_name_ready(syn_registry_scope_all),

    %% check
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_ab, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_ab, [node()]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_bc, [SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_bc, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_c, []),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_all, [node(), SlaveNode1]).

three_nodes_join_leave_and_monitor(Config) ->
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
    PidRemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidRemoteOn2 = syn_test_suite_helper:start_process(SlaveNode2),

    %% check
    [] = syn:members(scope_ab, {group, "one"}),
    [] = rpc:call(SlaveNode1, syn, members, [scope_ab, {group, "one"}]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, members, [scope_ab, {group, "one"}])),
    false = syn:is_member(scope_ab, {group, "one"}, Pid),
    false = syn:is_member(scope_ab, {group, "one"}, PidWithMeta),
    false = syn:is_member(scope_ab, {group, "one"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_member, [scope_ab, {group, "one"}, Pid])),

    [] = syn:local_members(scope_ab, {group, "one"}),
    [] = rpc:call(SlaveNode1, syn, local_members, [scope_ab, {group, "one"}]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, local_members, [scope_ab, {group, "one"}])),
    false = syn:is_local_member(scope_ab, {group, "one"}, Pid),
    false = syn:is_local_member(scope_ab, {group, "one"}, PidWithMeta),
    false = syn:is_local_member(scope_ab, {group, "one"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_local_member, [scope_ab, {group, "one"}, Pid])),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:members(scope_bc, {group, "one"})),
    [] = rpc:call(SlaveNode1, syn, members, [scope_bc, {group, "one"}]),
    [] = rpc:call(SlaveNode2, syn, members, [scope_bc, {group, "one"}]),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:local_members(scope_bc, {group, "one"})),
    [] = rpc:call(SlaveNode1, syn, local_members, [scope_bc, {group, "one"}]),
    [] = rpc:call(SlaveNode2, syn, local_members, [scope_bc, {group, "one"}]),

    [] = syn:members(scope_ab, {group, "two"}),
    [] = rpc:call(SlaveNode1, syn, members, [scope_ab, {group, "two"}]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, members, [scope_ab, {group, "two"}])),
    false = syn:is_member(scope_ab, {group, "two"}, Pid),
    false = syn:is_member(scope_ab, {group, "two"}, PidWithMeta),
    false = syn:is_member(scope_ab, {group, "two"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_member, [scope_ab, {group, "two"}, Pid])),

    [] = syn:local_members(scope_ab, {group, "two"}),
    [] = rpc:call(SlaveNode1, syn, local_members, [scope_ab, {group, "two"}]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, local_members, [scope_ab, {group, "two"}])),
    false = syn:is_local_member(scope_ab, {group, "two"}, Pid),
    false = syn:is_local_member(scope_ab, {group, "two"}, PidWithMeta),
    false = syn:is_local_member(scope_ab, {group, "two"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_local_member, [scope_ab, {group, "two"}, Pid])),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:members(scope_bc, {group, "two"})),
    [] = rpc:call(SlaveNode1, syn, members, [scope_bc, {group, "two"}]),
    [] = rpc:call(SlaveNode2, syn, members, [scope_bc, {group, "two"}]),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:local_members(scope_bc, {group, "two"})),
    [] = rpc:call(SlaveNode1, syn, local_members, [scope_bc, {group, "two"}]),
    [] = rpc:call(SlaveNode2, syn, local_members, [scope_bc, {group, "two"}]),

    %% join
    ok = syn:join(scope_ab, {group, "one"}, Pid),
    ok = syn:join(scope_ab, {group, "one"}, PidWithMeta, <<"with meta">>),
    ok = rpc:call(SlaveNode1, syn, join, [scope_bc, {group, "two"}, PidRemoteOn1]),
    ok = syn:join(scope_ab, {group, "two"}, Pid),
    ok = syn:join(scope_ab, {group, "two"}, PidWithMeta, "with-meta-2"),

    %% errors
    {error, not_alive} = syn:join(scope_ab, {"pid not alive"}, list_to_pid("<0.9999.0>")),
    {error, not_in_group} = syn:leave(scope_ab, {group, "three"}, Pid),
    {'EXIT', {{invalid_remote_scope, scope_ab, SlaveNode2}, _}} = (catch syn:join(scope_ab, {group, "one"}, PidRemoteOn2)),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, <<"with meta">>}]),
        fun() -> lists:sort(syn:members(scope_ab, {group, "one"})) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, <<"with meta">>}]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_ab, {group, "one"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, members, [scope_ab, {group, "one"}])),
    true = syn:is_member(scope_ab, {group, "one"}, Pid),
    true = syn:is_member(scope_ab, {group, "one"}, PidWithMeta),
    false = syn:is_member(scope_ab, {group, "one"}, PidRemoteOn1),
    true = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, Pid]),
    true = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_member, [scope_ab, {group, "one"}, Pid])),

    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, <<"with meta">>}]),
        fun() -> lists:sort(syn:local_members(scope_ab, {group, "one"})) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_ab, {group, "one"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, local_members, [scope_ab, {group, "one"}])),
    true = syn:is_local_member(scope_ab, {group, "one"}, Pid),
    true = syn:is_local_member(scope_ab, {group, "one"}, PidWithMeta),
    false = syn:is_local_member(scope_ab, {group, "one"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_local_member, [scope_ab, {group, "one"}, Pid])),

    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, "with-meta-2"}]),
        fun() -> lists:sort(syn:members(scope_ab, {group, "two"})) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, "with-meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_ab, {group, "two"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, members, [scope_ab, {group, "two"}])),
    true = syn:is_member(scope_ab, {group, "two"}, Pid),
    true = syn:is_member(scope_ab, {group, "two"}, PidWithMeta),
    false = syn:is_member(scope_ab, {group, "two"}, PidRemoteOn1),
    true = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, Pid]),
    true = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_member, [scope_ab, {group, "two"}, Pid])),

    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, "with-meta-2"}]),
        fun() -> lists:sort(syn:local_members(scope_ab, {group, "two"})) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_ab, {group, "two"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, local_members, [scope_ab, {group, "two"}])),
    true = syn:is_local_member(scope_ab, {group, "two"}, Pid),
    true = syn:is_local_member(scope_ab, {group, "two"}, PidWithMeta),
    false = syn:is_local_member(scope_ab, {group, "two"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_local_member, [scope_ab, {group, "two"}, Pid])),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:members(scope_bc, {group, "two"})),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, undefined}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_bc, {group, "two"}])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, undefined}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_bc, {group, "two"}])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:local_members(scope_bc, {group, "two"})),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, undefined}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_bc, {group, "two"}])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_bc, {group, "two"}])) end
    ),

    2 = syn:group_count(scope_ab),
    2 = syn:group_count(scope_ab, node()),
    0 = syn:group_count(scope_ab, SlaveNode1),
    0 = syn:group_count(scope_ab, SlaveNode2),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode2)),
    2 = rpc:call(SlaveNode1, syn, group_count, [scope_ab]),
    2 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, node()]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, SlaveNode2]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode2]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, node()])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, SlaveNode1])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, SlaveNode2])),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode2]),

    %% re-join to edit meta
    ok = syn:join(scope_ab, {group, "one"}, PidWithMeta, <<"with updated meta">>),
    ok = rpc:call(SlaveNode2, syn, join, [scope_bc, {group, "two"}, PidRemoteOn1, added_meta]), %% updated on slave 2

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, <<"with updated meta">>}]),
        fun() -> lists:sort(syn:members(scope_ab, {group, "one"})) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, <<"with updated meta">>}]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_ab, {group, "one"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, members, [scope_ab, {group, "one"}])),

    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, <<"with updated meta">>}]),
        fun() -> lists:sort(syn:local_members(scope_ab, {group, "one"})) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_ab, {group, "one"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, local_members, [scope_ab, {group, "one"}])),

    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, "with-meta-2"}]),
        fun() -> lists:sort(syn:members(scope_ab, {group, "two"})) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, "with-meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_ab, {group, "two"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, members, [scope_ab, {group, "two"}])),

    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, "with-meta-2"}]),
        fun() -> lists:sort(syn:local_members(scope_ab, {group, "two"})) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_ab, {group, "two"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, local_members, [scope_ab, {group, "two"}])),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:members(scope_bc, {group, "two"})),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, added_meta}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_bc, {group, "two"}])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, added_meta}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_bc, {group, "two"}])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:local_members(scope_bc, {group, "two"})),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, added_meta}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_bc, {group, "two"}])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_bc, {group, "two"}])) end
    ),

    2 = syn:group_count(scope_ab),
    2 = syn:group_count(scope_ab, node()),
    0 = syn:group_count(scope_ab, SlaveNode1),
    0 = syn:group_count(scope_ab, SlaveNode2),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode2)),
    2 = rpc:call(SlaveNode1, syn, group_count, [scope_ab]),
    2 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, node()]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, SlaveNode2]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode2]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, node()])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, SlaveNode1])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, SlaveNode2])),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode2]),

    ok = syn:join(scope_ab, {group, "two"}, PidRemoteOn1),
    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, "with-meta-2"}, {PidRemoteOn1, undefined}]),
        fun() -> lists:sort(syn:members(scope_ab, {group, "two"})) end
    ),

    %% crash scope process to ensure that monitors get recreated
    exit(whereis(syn_pg_scope_ab), kill),
    syn_test_suite_helper:wait_process_name_ready(syn_pg_scope_ab),

    syn_test_suite_helper:assert_wait(
        lists:sort([{Pid, undefined}, {PidWithMeta, "with-meta-2"}, {PidRemoteOn1, undefined}]),
        fun() -> lists:sort(syn:members(scope_ab, {group, "two"})) end
    ),

    %% kill process
    syn_test_suite_helper:kill_process(Pid),
    syn_test_suite_helper:kill_process(PidRemoteOn1),
    %% leave
    ok = syn:leave(scope_ab, {group, "one"}, PidWithMeta),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:members(scope_ab, {group, "one"})) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_ab, {group, "one"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, members, [scope_ab, {group, "one"}])),
    false = syn:is_member(scope_ab, {group, "one"}, Pid),
    false = syn:is_member(scope_ab, {group, "one"}, PidWithMeta),
    false = syn:is_member(scope_ab, {group, "one"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "one"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_member, [scope_ab, {group, "one"}, Pid])),

    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:local_members(scope_ab, {group, "one"})) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_ab, {group, "one"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, local_members, [scope_ab, {group, "one"}])),
    false = syn:is_local_member(scope_ab, {group, "one"}, Pid),
    false = syn:is_local_member(scope_ab, {group, "one"}, PidWithMeta),
    false = syn:is_local_member(scope_ab, {group, "one"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "one"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_local_member, [scope_ab, {group, "one"}, Pid])),

    syn_test_suite_helper:assert_wait(
        [{PidWithMeta, "with-meta-2"}],
        fun() -> lists:sort(syn:members(scope_ab, {group, "two"})) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidWithMeta, "with-meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_ab, {group, "two"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, members, [scope_ab, {group, "two"}])),
    false = syn:is_member(scope_ab, {group, "two"}, Pid),
    true = syn:is_member(scope_ab, {group, "two"}, PidWithMeta),
    false = syn:is_member(scope_ab, {group, "two"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, Pid]),
    true = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_member, [scope_ab, {group, "two"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_member, [scope_ab, {group, "two"}, Pid])),

    syn_test_suite_helper:assert_wait(
        [{PidWithMeta, "with-meta-2"}],
        fun() -> lists:sort(syn:local_members(scope_ab, {group, "two"})) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_ab, {group, "two"}])) end
    ),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, local_members, [scope_ab, {group, "two"}])),
    false = syn:is_local_member(scope_ab, {group, "two"}, Pid),
    true = syn:is_local_member(scope_ab, {group, "two"}, PidWithMeta),
    false = syn:is_local_member(scope_ab, {group, "two"}, PidRemoteOn1),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, Pid]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, PidWithMeta]),
    false = rpc:call(SlaveNode1, syn, is_local_member, [scope_ab, {group, "two"}, PidRemoteOn1]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, is_local_member, [scope_ab, {group, "two"}, Pid])),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:members(scope_bc, {group, "two"})),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_bc, {group, "two"}])) end
    ),
    syn_test_suite_helper:assert_wait(
        [], fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_bc, {group, "two"}])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:local_members(scope_bc, {group, "two"})),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_bc, {group, "two"}])) end
    ),
    syn_test_suite_helper:assert_wait(
        [], fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_bc, {group, "two"}])) end
    ),

    1 = syn:group_count(scope_ab),
    1 = syn:group_count(scope_ab, node()),
    0 = syn:group_count(scope_ab, SlaveNode1),
    0 = syn:group_count(scope_ab, SlaveNode2),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode2)),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_ab]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, node()]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_ab, SlaveNode2]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode2]),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, node()])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, SlaveNode1])),
    {badrpc, {'EXIT', {{invalid_scope, scope_ab}, _}}} = (catch rpc:call(SlaveNode2, syn, group_count, [scope_ab, SlaveNode2])),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode2]),

    %% errors
    {error, not_in_group} = syn:leave(scope_ab, {group, "one"}, PidWithMeta).

three_nodes_join_filter_unknown_node(Config) ->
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
    {syn_pg_scope_bc, SlaveNode1} ! {'3.5', sync_join, self(), <<"group-name">>, InvalidPid, undefined, os:system_time(millisecond), normal},

    %% check
    false = rpc:call(SlaveNode1, syn, is_member, [scope_bc, <<"group-name">>, InvalidPid]).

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

    %% join
    ok = rpc:call(SlaveNode1, syn, join, [scope_all, <<"common-group">>, PidRemoteOn1, "meta-1"]),
    ok = rpc:call(SlaveNode2, syn, join, [scope_all, <<"common-group">>, PidRemoteOn2, "meta-2"]),
    ok = rpc:call(SlaveNode2, syn, join, [scope_all, <<"group-2">>, PidRemoteOn2, "other-meta"]),
    ok = rpc:call(SlaveNode1, syn, join, [scope_bc, <<"scoped-on-bc">>, PidRemoteOn1, "scoped-meta-1"]),
    ok = rpc:call(SlaveNode2, syn, join, [scope_bc, <<"scoped-on-bc">>, PidRemoteOn2, "scoped-meta-2"]),

    %% form full cluster
    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope_all]),

    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),
    syn_test_suite_helper:wait_process_name_ready(syn_pg_scope_all),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "meta-1"}, {PidRemoteOn2, "meta-2"}]),
        fun() -> lists:sort(syn:members(scope_all, <<"common-group">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "meta-1"}, {PidRemoteOn2, "meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_all, <<"common-group">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "meta-1"}, {PidRemoteOn2, "meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_all, <<"common-group">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:local_members(scope_all, <<"common-group">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, "meta-1"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_all, <<"common-group">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_all, <<"common-group">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(syn:members(scope_all, <<"group-2">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_all, <<"group-2">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_all, <<"group-2">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:local_members(scope_all, <<"group-2">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_all, <<"group-2">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_all, <<"group-2">>])) end
    ),

    2 = syn:group_count(scope_all),
    0 = syn:group_count(scope_all, node()),
    1 = syn:group_count(scope_all, SlaveNode1),
    2 = syn:group_count(scope_all, SlaveNode2),
    2 = rpc:call(SlaveNode1, syn, group_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_all, SlaveNode1]),
    2 = rpc:call(SlaveNode1, syn, group_count, [scope_all, SlaveNode2]),
    2 = rpc:call(SlaveNode2, syn, group_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_all, SlaveNode1]),
    2 = rpc:call(SlaveNode2, syn, group_count, [scope_all, SlaveNode2]),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:members(scope_bc, <<"scoped-on-bc">>)),
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "scoped-meta-1"}, {PidRemoteOn2, "scoped-meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_bc, <<"scoped-on-bc">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "scoped-meta-1"}, {PidRemoteOn2, "scoped-meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_bc, <<"scoped-on-bc">>])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:local_members(scope_bc, <<"scoped-on-bc">>)),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, "scoped-meta-1"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_bc, <<"scoped-on-bc">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "scoped-meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_bc, <<"scoped-on-bc">>])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode2)),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode1]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode2]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode1]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode2]),

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "meta-1"}, {PidRemoteOn2, "meta-2"}]),
        fun() -> lists:sort(syn:members(scope_all, <<"common-group">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, "meta-1"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_all, <<"common-group">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_all, <<"common-group">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:local_members(scope_all, <<"common-group">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, "meta-1"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_all, <<"common-group">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_all, <<"common-group">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(syn:members(scope_all, <<"group-2">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_all, <<"group-2">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_all, <<"group-2">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:local_members(scope_all, <<"group-2">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_all, <<"group-2">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_all, <<"group-2">>])) end
    ),

    2 = syn:group_count(scope_all),
    0 = syn:group_count(scope_all, node()),
    1 = syn:group_count(scope_all, SlaveNode1),
    2 = syn:group_count(scope_all, SlaveNode2),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_all, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_all, SlaveNode2]),
    2 = rpc:call(SlaveNode2, syn, group_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_all, node()]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_all, SlaveNode1]),
    2 = rpc:call(SlaveNode2, syn, group_count, [scope_all, SlaveNode2]),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:members(scope_bc, <<"scoped-on-bc">>)),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, "scoped-meta-1"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_bc, <<"scoped-on-bc">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "scoped-meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_bc, <<"scoped-on-bc">>])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:local_members(scope_bc, <<"scoped-on-bc">>)),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, "scoped-meta-1"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_bc, <<"scoped-on-bc">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "scoped-meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_bc, <<"scoped-on-bc">>])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode2)),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode1]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode2]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, node()]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode1]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode2]),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "meta-1"}, {PidRemoteOn2, "meta-2"}]),
        fun() -> lists:sort(syn:members(scope_all, <<"common-group">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "meta-1"}, {PidRemoteOn2, "meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_all, <<"common-group">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "meta-1"}, {PidRemoteOn2, "meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_all, <<"common-group">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:local_members(scope_all, <<"common-group">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, "meta-1"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_all, <<"common-group">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_all, <<"common-group">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(syn:members(scope_all, <<"group-2">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_all, <<"group-2">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_all, <<"group-2">>])) end
    ),

    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:local_members(scope_all, <<"group-2">>)) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_all, <<"group-2">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "other-meta"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_all, <<"group-2">>])) end
    ),

    2 = syn:group_count(scope_all),
    0 = syn:group_count(scope_all, node()),
    1 = syn:group_count(scope_all, SlaveNode1),
    2 = syn:group_count(scope_all, SlaveNode2),
    2 = rpc:call(SlaveNode1, syn, group_count, [scope_all]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_all, SlaveNode1]),
    2 = rpc:call(SlaveNode1, syn, group_count, [scope_all, SlaveNode2]),
    2 = rpc:call(SlaveNode2, syn, group_count, [scope_all]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_all, node()]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_all, SlaveNode1]),
    2 = rpc:call(SlaveNode2, syn, group_count, [scope_all, SlaveNode2]),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:members(scope_bc, <<"scoped-on-bc">>)),
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "scoped-meta-1"}, {PidRemoteOn2, "scoped-meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, members, [scope_bc, <<"scoped-on-bc">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([{PidRemoteOn1, "scoped-meta-1"}, {PidRemoteOn2, "scoped-meta-2"}]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, members, [scope_bc, <<"scoped-on-bc">>])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:local_members(scope_bc, <<"scoped-on-bc">>)),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn1, "scoped-meta-1"}],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, local_members, [scope_bc, <<"scoped-on-bc">>])) end
    ),
    syn_test_suite_helper:assert_wait(
        [{PidRemoteOn2, "scoped-meta-2"}],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, local_members, [scope_bc, <<"scoped-on-bc">>])) end
    ),

    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, node())),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode1)),
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:group_count(scope_bc, SlaveNode2)),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode1]),
    1 = rpc:call(SlaveNode1, syn, group_count, [scope_bc, SlaveNode2]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc]),
    0 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, node()]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode1]),
    1 = rpc:call(SlaveNode2, syn, group_count, [scope_bc, SlaveNode2]).

three_nodes_custom_event_handler_joined_left(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% add custom handler for callbacks & scopes (using ENV)
    rpc:call(SlaveNode2, application, set_env, [syn, scopes, [scope_all]]),
    rpc:call(SlaveNode2, application, set_env, [syn, event_handler, syn_test_event_handler_callbacks]),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add custom handler for callbacks
    syn:set_event_handler(syn_test_event_handler_callbacks),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_callbacks]),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),

    %% wait for full scope discovery
    syn_test_suite_helper:assert_scope_subcluster(pg,node(), scope_all, [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode1, scope_all, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_scope_subcluster(pg,SlaveNode2, scope_all, [node(), SlaveNode1]),

    %% init
    TestPid = self(),
    LocalNode = node(),

    %% start process
    Pid = syn_test_suite_helper:start_process(),
    Pid2 = syn_test_suite_helper:start_process(),

    %% ---> on join
    ok = syn:join(scope_all, "my-group", Pid, {recipient, TestPid, <<"meta">>}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_joined, LocalNode, scope_all, "my-group", Pid, <<"meta">>, normal},
        {on_process_joined, SlaveNode1, scope_all, "my-group", Pid, <<"meta">>, normal},
        {on_process_joined, SlaveNode2, scope_all, "my-group", Pid, <<"meta">>, normal}
    ]),

    %% join from another node
    ok = rpc:call(SlaveNode1, syn, join, [scope_all, "my-group", Pid2, {recipient, self(), <<"meta-for-2">>}]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_joined, LocalNode, scope_all, "my-group", Pid2, <<"meta-for-2">>, normal},
        {on_process_joined, SlaveNode1, scope_all, "my-group", Pid2, <<"meta-for-2">>, normal},
        {on_process_joined, SlaveNode2, scope_all, "my-group", Pid2, <<"meta-for-2">>, normal}
    ]),

    %% ---> on meta update
    ok = syn:join(scope_all, "my-group", Pid, {recipient, self(), <<"new-meta-0">>}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_group_process_updated, LocalNode, scope_all, "my-group", Pid, <<"new-meta-0">>, normal},
        {on_group_process_updated, SlaveNode1, scope_all, "my-group", Pid, <<"new-meta-0">>, normal},
        {on_group_process_updated, SlaveNode2, scope_all, "my-group", Pid, <<"new-meta-0">>, normal},
        {on_group_process_updated, LocalNode, scope_all, "my-group", Pid, <<"meta">>, <<"new-meta-0">>, normal},
        {on_group_process_updated, SlaveNode1, scope_all, "my-group", Pid, <<"meta">>, <<"new-meta-0">>, normal},
        {on_group_process_updated, SlaveNode2, scope_all, "my-group", Pid, <<"meta">>, <<"new-meta-0">>, normal}
    ]),

    %% update meta from another node
    ok = rpc:call(SlaveNode1, syn, join, [scope_all, "my-group", Pid, {recipient, self(), <<"new-meta">>}]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_group_process_updated, LocalNode, scope_all, "my-group", Pid, <<"new-meta">>, normal},
        {on_group_process_updated, SlaveNode1, scope_all, "my-group", Pid, <<"new-meta">>, normal},
        {on_group_process_updated, SlaveNode2, scope_all, "my-group", Pid, <<"new-meta">>, normal},
        {on_group_process_updated, LocalNode, scope_all, "my-group", Pid, <<"new-meta-0">>, <<"new-meta">>, normal},
        {on_group_process_updated, SlaveNode1, scope_all, "my-group", Pid, <<"new-meta-0">>, <<"new-meta">>, normal},
        {on_group_process_updated, SlaveNode2, scope_all, "my-group", Pid, <<"new-meta-0">>, <<"new-meta">>, normal}
    ]),

    %% ---> on left
    ok = syn:leave(scope_all, "my-group", Pid),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_left, LocalNode, scope_all, "my-group", Pid, <<"new-meta">>, normal},
        {on_process_left, SlaveNode1, scope_all, "my-group", Pid, <<"new-meta">>, normal},
        {on_process_left, SlaveNode2, scope_all, "my-group", Pid, <<"new-meta">>, normal}
    ]),

    %% leave from another node
    ok = rpc:call(SlaveNode1, syn, leave, [scope_all, "my-group", Pid2]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_left, LocalNode, scope_all, "my-group", Pid2, <<"meta-for-2">>, normal},
        {on_process_left, SlaveNode1, scope_all, "my-group", Pid2, <<"meta-for-2">>, normal},
        {on_process_left, SlaveNode2, scope_all, "my-group", Pid2, <<"meta-for-2">>, normal}
    ]),

    %% clean & check (no callbacks since process has left)
    syn_test_suite_helper:kill_process(Pid),
    syn_test_suite_helper:assert_empty_queue(),

    %% ---> after a netsplit
    PidRemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    ok = syn:join(scope_all, remote_on_1, PidRemoteOn1, {recipient, self(), <<"netsplit">>}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_joined, LocalNode, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, normal},
        {on_process_joined, SlaveNode1, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, normal},
        {on_process_joined, SlaveNode2, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, normal}
    ]),

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_left, SlaveNode2, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, {syn_remote_scope_node_down, scope_all, SlaveNode1}}
    ]),

    %% ---> after a re-join
    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_joined, SlaveNode2, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, {syn_remote_scope_node_up, scope_all, SlaveNode1}}
    ]),

    %% clean
    syn_test_suite_helper:kill_process(PidRemoteOn1),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_left, LocalNode, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, killed},
        {on_process_left, SlaveNode1, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, killed},
        {on_process_left, SlaveNode2, scope_all, remote_on_1, PidRemoteOn1, <<"netsplit">>, killed}
    ]),

    %% ---> don't call on monitor rebuild
    %% crash the scope process on local
    syn_test_suite_helper:kill_process(syn_pg_scope_all),
    syn_test_suite_helper:wait_process_name_ready(syn_pg_scope_all),

    %% no messages
    syn_test_suite_helper:assert_empty_queue(),

    %% ---> call if process died during the scope process crash
    TransientPid = syn_test_suite_helper:start_process(),
    ok = syn:join(scope_all, "transient-group", TransientPid, {recipient, self(), "transient-meta"}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_joined, LocalNode, scope_all, "transient-group", TransientPid, "transient-meta", normal},
        {on_process_joined, SlaveNode1, scope_all, "transient-group", TransientPid, "transient-meta", normal},
        {on_process_joined, SlaveNode2, scope_all, "transient-group", TransientPid, "transient-meta", normal}
    ]),

    %% crash the scope process & fake a died process on local
    InvalidPid = list_to_pid("<0.9999.0>"),
    add_to_local_table(scope_all, "invalid-group", InvalidPid, {recipient, self(), "invalid-meta"}, 0, undefined),
    syn_test_suite_helper:kill_process(syn_pg_scope_all),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_left, LocalNode, scope_all, "invalid-group", InvalidPid, "invalid-meta", undefined},
        {on_process_left, SlaveNode1, scope_all, "transient-group", TransientPid, "transient-meta", {syn_remote_scope_node_down, scope_all, LocalNode}},
        {on_process_left, SlaveNode2, scope_all, "transient-group", TransientPid, "transient-meta", {syn_remote_scope_node_down, scope_all, LocalNode}},
        {on_process_joined, SlaveNode1, scope_all, "transient-group", TransientPid, "transient-meta", {syn_remote_scope_node_up, scope_all, LocalNode}},
        {on_process_joined, SlaveNode2, scope_all, "transient-group", TransientPid, "transient-meta", {syn_remote_scope_node_up, scope_all, LocalNode}}
    ]).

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
    [syn_test_suite_helper:assert_scope_subcluster(pg, Node, Scope, Nodes -- [Node])
        || Node <- Nodes, Scope <- [scope_all, scope_own]],

    TestPid = self(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),

    ok = syn:join(scope_all, "group", PidOn1, {recipient, TestPid, "meta"}),
    ok = syn:join(scope_own, "group", PidOn1, {recipient, TestPid, "meta"}),
    syn_test_suite_helper:assert_received_messages(
        [{on_process_joined, Node, scope_all, "group", PidOn1, "meta", normal} || Node <- Nodes] ++
        [{scope_handler, on_process_joined, Node, scope_own, "group", PidOn1, "meta", normal} || Node <- Nodes]
    ),

    %% the event handler of the scope doesn't export the callback: no node calls one for it
    syn_test_suite_helper:kill_process(PidOn1),
    syn_test_suite_helper:assert_received_messages(
        [{on_process_left, Node, scope_all, "group", PidOn1, "meta", killed} || Node <- Nodes]
    ),
    [syn_test_suite_helper:assert_wait([], fun() -> rpc:call(Node, syn, members, [scope_own, "group"]) end)
        || Node <- Nodes].

three_nodes_publish(Config) ->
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
    TestMessage = test_message,
    TestPid = self(),
    SubscriberLoop = fun() -> subscriber_loop(TestPid, TestMessage) end,

    Pid = syn_test_suite_helper:start_process(SubscriberLoop),
    Pid2 = syn_test_suite_helper:start_process(SubscriberLoop),
    PidRemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1, SubscriberLoop),
    PidRemoteOn2 = syn_test_suite_helper:start_process(SlaveNode2, SubscriberLoop),

    %% join
    ok = syn:join(scope_ab, <<"subscribers">>, Pid),
    ok = syn:join(scope_ab, <<"subscribers-2">>, Pid2),
    ok = syn:join(scope_ab, <<"subscribers">>, PidRemoteOn1),
    ok = rpc:call(SlaveNode1, syn, join, [scope_bc, <<"subscribers">>, PidRemoteOn1]),
    ok = rpc:call(SlaveNode2, syn, join, [scope_bc, <<"subscribers">>, PidRemoteOn2]),

    %% ---> publish
    {ok, 2} = syn:publish(scope_ab, <<"subscribers">>, TestMessage),

    syn_test_suite_helper:assert_received_messages([
        {done, Pid},
        {done, PidRemoteOn1}
    ]),

    %% errors
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:publish(scope_bc, <<"subscribers">>, TestMessage)),

    %% on other scope
    {ok, 2} = rpc:call(SlaveNode1, syn, publish, [scope_bc, <<"subscribers">>, TestMessage]),

    syn_test_suite_helper:assert_received_messages([
        {done, PidRemoteOn1},
        {done, PidRemoteOn2}
    ]),

    %% non-existent
    {ok, 0} = syn:publish(scope_ab, <<"non-existent">>, TestMessage),
    %% no messages
    syn_test_suite_helper:assert_empty_queue(),

    %% ---> publish local
    {ok, 1} = syn:local_publish(scope_ab, <<"subscribers">>, test_message),

    syn_test_suite_helper:assert_received_messages([
        {done, Pid}
    ]),

    %% non-existent
    {ok, 0} = syn:local_publish(scope_ab, <<"non-existent">>, TestMessage),
    %% no messages
    syn_test_suite_helper:assert_empty_queue().

three_nodes_multi_call(Config) ->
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
    %% a member that doesn't answer before the timeout of the calls below, however long the joins take
    RecipientLoopLate = fun() -> timer:sleep(5000), recipient_loop() end,

    Pid = syn_test_suite_helper:start_process(fun recipient_loop/0),
    Pid2 = syn_test_suite_helper:start_process(RecipientLoopLate),
    PidRemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1, fun recipient_loop/0),
    PidRemoteOn2 = syn_test_suite_helper:start_process(SlaveNode2, fun recipient_loop/0),

    %% join
    ok = syn:join(scope_ab, <<"recipients">>, Pid, "meta-1"),
    ok = syn:join(scope_ab, <<"recipients">>, Pid2),
    ok = syn:join(scope_ab, <<"recipients">>, PidRemoteOn1, "meta-on-ab-1"),
    ok = rpc:call(SlaveNode1, syn, join, [scope_bc, <<"recipients">>, PidRemoteOn1, "meta-on-bc-1"]),
    ok = rpc:call(SlaveNode2, syn, join, [scope_bc, <<"recipients">>, PidRemoteOn2, "meta-on-bc-2"]),

    %% errors
    {'EXIT', {{invalid_scope, scope_bc}, _}} = (catch syn:multi_call(scope_bc, <<"recipients">>, test_message, 100)),

    %% ---> multi_call
    {RepliesAB, BadRepliesAB} = syn:multi_call(scope_ab, <<"recipients">>, test_message_ab, 100),

    RepliesABSorted = lists:sort(RepliesAB),
    RepliesABSorted = lists:sort([
        {{Pid, "meta-1"}, {reply, test_message_ab, Pid, "meta-1"}},
        {{PidRemoteOn1, "meta-on-ab-1"}, {reply, test_message_ab, PidRemoteOn1, "meta-on-ab-1"}}
    ]),
    BadRepliesAB = [{Pid2, undefined}],

    %% different scope
    {RepliesBC, BadRepliesBC} = rpc:call(SlaveNode1, syn, multi_call, [scope_bc, <<"recipients">>, test_message_bc, 100]),

    RepliesBCSorted = lists:sort(RepliesBC),
    RepliesBCSorted = lists:sort([
        {{PidRemoteOn1, "meta-on-bc-1"}, {reply, test_message_bc, PidRemoteOn1, "meta-on-bc-1"}},
        {{PidRemoteOn2, "meta-on-bc-2"}, {reply, test_message_bc, PidRemoteOn2, "meta-on-bc-2"}}
    ]),
    BadRepliesBC = [].

three_nodes_group_names(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all]]),

    %% start processes
    Pid = syn_test_suite_helper:start_process(),
    Pid2 = syn_test_suite_helper:start_process(),
    PidRemoteOn1 = syn_test_suite_helper:start_process(SlaveNode1),
    PidRemoteOn2 = syn_test_suite_helper:start_process(SlaveNode2),

    %% join
    ok = syn:join(scope_all, <<"subscribers">>, Pid),
    ok = syn:join(scope_all, <<"subscribers">>, Pid2),
    ok = syn:join(scope_all, <<"subscribers-2">>, Pid),
    ok = syn:join(scope_all, <<"subscribers-2">>, PidRemoteOn1),
    ok = syn:join(scope_all, <<"subscribers-2">>, PidRemoteOn2),
    ok = syn:join(scope_all, <<"subscribers-3">>, PidRemoteOn1),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-2">>, <<"subscribers-3">>]),
        fun() -> lists:sort(syn:group_names(scope_all)) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-2">>]),
        fun() -> lists:sort(syn:group_names(scope_all, node())) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers-2">>, <<"subscribers-3">>]),
        fun() -> lists:sort(syn:group_names(scope_all, SlaveNode1)) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-2">>],
        fun() -> lists:sort(syn:group_names(scope_all, SlaveNode2)) end
    ),

    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-2">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all])) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-2">>]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, node()])) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers-2">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, SlaveNode1])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-2">>],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, SlaveNode2])) end
    ),

    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-2">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all])) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-2">>]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, node()])) end
    ),
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers-2">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, SlaveNode1])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-2">>],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, SlaveNode2])) end
    ),

    %% leave
    ok = syn:leave(scope_all, <<"subscribers-2">>, Pid),
    ok = syn:leave(scope_all, <<"subscribers-2">>, PidRemoteOn1),
    ok = syn:leave(scope_all, <<"subscribers-2">>, PidRemoteOn2),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-3">>]),
        fun() -> lists:sort(syn:group_names(scope_all)) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(syn:group_names(scope_all, node())) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-3">>],
        fun() -> lists:sort(syn:group_names(scope_all, SlaveNode1)) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:group_names(scope_all, SlaveNode2)) end
    ),

    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, node()])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-3">>],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, SlaveNode1])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, SlaveNode2])) end
    ),

    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, node()])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-3">>],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, SlaveNode1])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, SlaveNode2])) end
    ),

    %% partial netsplit (1 cannot see 2)
    syn_test_suite_helper:disconnect_nodes(SlaveNode1, SlaveNode2),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node()]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node()]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-3">>]),
        fun() -> lists:sort(syn:group_names(scope_all)) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(syn:group_names(scope_all, node())) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-3">>],
        fun() -> lists:sort(syn:group_names(scope_all, SlaveNode1)) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:group_names(scope_all, SlaveNode2)) end
    ),

    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, node()])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-3">>],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, SlaveNode1])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, SlaveNode2])) end
    ),

    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, node()])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, SlaveNode1])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, SlaveNode2])) end
    ),

    %% re-join
    rpc:call(SlaveNode1, syn_test_suite_helper, connect_node, [SlaveNode2]),
    syn_test_suite_helper:assert_cluster(node(), [SlaveNode1, SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode1, [node(), SlaveNode2]),
    syn_test_suite_helper:assert_cluster(SlaveNode2, [node(), SlaveNode1]),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-3">>]),
        fun() -> lists:sort(syn:group_names(scope_all)) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(syn:group_names(scope_all, node())) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-3">>],
        fun() -> lists:sort(syn:group_names(scope_all, SlaveNode1)) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(syn:group_names(scope_all, SlaveNode2)) end
    ),

    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, node()])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-3">>],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, SlaveNode1])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode1, syn, group_names, [scope_all, SlaveNode2])) end
    ),

    syn_test_suite_helper:assert_wait(
        lists:sort([<<"subscribers">>, <<"subscribers-3">>]),
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers">>],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, node()])) end
    ),
    syn_test_suite_helper:assert_wait(
        [<<"subscribers-3">>],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, SlaveNode1])) end
    ),
    syn_test_suite_helper:assert_wait(
        [],
        fun() -> lists:sort(rpc:call(SlaveNode2, syn, group_names, [scope_all, SlaveNode2])) end
    ).

three_nodes_member_and_update(Config) ->
    %% get slaves
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    SlaveNode2 = proplists:get_value(syn_slave_2, Config),

    %% start syn on nodes
    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = rpc:call(SlaveNode2, syn, start, []),

    %% add scopes
    ok = syn:add_node_to_scopes([scope_all]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_all]]),
    ok = rpc:call(SlaveNode2, syn, add_node_to_scopes, [[scope_all]]),

    %% start processes
    Pid = syn_test_suite_helper:start_process(),
    PidOn1 = syn_test_suite_helper:start_process(SlaveNode1),

    %% init
    TestPid = self(),
    LocalNode = node(),

    %% join
    ok = syn:join(scope_all, "my-group", Pid, {recipient, TestPid, 10}),

    %% rejoin with same data
    ok = syn:join(scope_all, "my-group", Pid, {recipient, TestPid, 10}),
    ok = rpc:call(SlaveNode1, syn, join, [scope_all, "my-group", Pid, {recipient, TestPid, 10}]),

    %% retrieve
    {Pid, {recipient, TestPid, 10}} = syn:member(scope_all, "my-group", Pid),
    undefined = syn:member(scope_all, "my-group", PidOn1),
    {'EXIT', {{invalid_scope, custom}, _}} = (catch syn:member(custom, "group", PidOn1)),

    %% add custom handler for callbacks
    syn:set_event_handler(syn_test_event_handler_callbacks),
    rpc:call(SlaveNode1, syn, set_event_handler, [syn_test_event_handler_callbacks]),
    rpc:call(SlaveNode2, syn, set_event_handler, [syn_test_event_handler_callbacks]),

    %% errors
    {error, undefined} = syn:update_member(scope_all, "my-group", PidOn1, fun(ExistingMeta) -> ExistingMeta end),
    InvalidPid = list_to_pid("<0.9999.0>"),
    {error, not_alive} = syn:update_member(scope_all, "my-group", InvalidPid, fun(ExistingMeta) -> ExistingMeta end),

    %% throw in calling process
    {'EXIT', {test_error, _Stacktrace}} = (catch syn:update_member(scope_all, "my-group", Pid, fun(_ExistingMeta) ->
        error(test_error)
    end)),

    %% update
    {ok, {Pid, {recipient, TestPid, 20}}} = syn:update_member(scope_all, "my-group", Pid, fun({recipient, TestPid0, Count}) ->
        {recipient, TestPid0, Count * 2}
    end),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> syn:member(scope_all, "my-group", Pid) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> rpc:call(SlaveNode1, syn, member, [scope_all, "my-group", Pid]) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> rpc:call(SlaveNode2, syn, member, [scope_all, "my-group", Pid]) end
    ),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_group_process_updated, LocalNode, scope_all, "my-group", Pid, 20, normal},
        {on_group_process_updated, SlaveNode1, scope_all, "my-group", Pid, 20, normal},
        {on_group_process_updated, SlaveNode2, scope_all, "my-group", Pid, 20, normal},
        {on_group_process_updated, LocalNode, scope_all, "my-group", Pid, 10, 20, normal},
        {on_group_process_updated, SlaveNode1, scope_all, "my-group", Pid, 10, 20, normal},
        {on_group_process_updated, SlaveNode2, scope_all, "my-group", Pid, 10, 20, normal}
    ]),

    %% update with same data
    {ok, {Pid, {recipient, TestPid, 20}}} = syn:update_member(scope_all, "my-group", Pid, fun({recipient, TestPid0, Count}) ->
        {recipient, TestPid0, Count}
    end),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> syn:member(scope_all, "my-group", Pid) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> rpc:call(SlaveNode1, syn, member, [scope_all, "my-group", Pid]) end
    ),
    syn_test_suite_helper:assert_wait(
        {Pid, {recipient, TestPid, 20}},
        fun() -> rpc:call(SlaveNode2, syn, member, [scope_all, "my-group", Pid]) end
    ),

    %% check no callbacks called
    timer:sleep(100),
    syn_test_suite_helper:assert_empty_queue(),

    %% join on remote
    ok = syn:join(scope_all, "my-group", PidOn1, {recipient, TestPid, 1000}),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_process_joined, LocalNode, scope_all, "my-group", PidOn1, 1000, normal},
        {on_process_joined, SlaveNode1, scope_all, "my-group", PidOn1, 1000, normal},
        {on_process_joined, SlaveNode2, scope_all, "my-group", PidOn1, 1000, normal}
    ]),

    %% update on remote
    {ok, {PidOn1, {recipient, TestPid, 1001}}} = syn:update_member(scope_all, "my-group", PidOn1, fun({recipient, TestPid0, Count}) ->
        {recipient, TestPid0, Count + 1}
    end),

    %% retrieve
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, 1001}},
        fun() -> syn:member(scope_all, "my-group", PidOn1) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, 1001}},
        fun() -> rpc:call(SlaveNode1, syn, member, [scope_all, "my-group", PidOn1]) end
    ),
    syn_test_suite_helper:assert_wait(
        {PidOn1, {recipient, TestPid, 1001}},
        fun() -> rpc:call(SlaveNode2, syn, member, [scope_all, "my-group", PidOn1]) end
    ),

    %% check callbacks called
    syn_test_suite_helper:assert_received_messages([
        {on_group_process_updated, LocalNode, scope_all, "my-group", PidOn1, 1001, normal},
        {on_group_process_updated, SlaveNode1, scope_all, "my-group", PidOn1, 1001, normal},
        {on_group_process_updated, SlaveNode2, scope_all, "my-group", PidOn1, 1001, normal},
        {on_group_process_updated, LocalNode, scope_all, "my-group", PidOn1, 1000, 1001, normal},
        {on_group_process_updated, SlaveNode1, scope_all, "my-group", PidOn1, 1000, 1001, normal},
        {on_group_process_updated, SlaveNode2, scope_all, "my-group", PidOn1, 1000, 1001, normal}
    ]).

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
        Self = self(),
        lists:foreach(fun(_) ->
            %% loop
            RandomMeta = rand:uniform(99999),
            ok = syn:join(scope_all, <<"concurrent-scope">>, Self, RandomMeta),
            %% random leave
            case rand:uniform(5) of
                1 -> syn:leave(scope_all, <<"concurrent-scope">>, Self);
                _ -> ok
            end,
            %% random sleep
            RndTime = rand:uniform(30),
            timer:sleep(RndTime)
        end, lists:seq(1, Iterations)),
        TestPid ! {done, node()}
    end,

    LocalNode = node(),

    %% spawn concurrent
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
            ResultPidLocal = lists:sort(syn:members(scope_all, <<"concurrent-scope">>)),
            ResultPidOn1 = lists:sort(rpc:call(SlaveNode1, syn, members, [scope_all, <<"concurrent-scope">>])),
            ResultPidOn2 = lists:sort(rpc:call(SlaveNode2, syn, members, [scope_all, <<"concurrent-scope">>])),
            ResultPidOn3 = lists:sort(rpc:call(SlaveNode3, syn, members, [scope_all, <<"concurrent-scope">>])),

            %% if unique set is of 1 element then they all contain the same result
            Ordset = ordsets:from_list([ResultPidLocal, ResultPidOn1, ResultPidOn2, ResultPidOn3]),
            ordsets:size(Ordset)
        end
    ).

three_nodes_ack_sync_reconciles_pg_snapshot(Config) ->
    %% ack_sync is authoritative for a remote node at its FIFO point. Process
    %% group entries absent from that snapshot must be removed, mirroring the
    %% registry reconciliation path.

    LocalNode = node(),
    SlaveNode1 = proplists:get_value(syn_slave_1, Config),

    ok = syn:start(),
    syn:set_event_handler(syn_test_event_handler_callbacks),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = syn:add_node_to_scopes([scope_reconcile]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_reconcile]]),

    syn_test_suite_helper:assert_scope_subcluster(pg, node(), scope_reconcile, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg, SlaveNode1, scope_reconcile, [node()]),

    %% the slave replies to discovery with its own ack_sync, which would wipe the membership injected below
    %% if it got here after it. A join on the slave goes out right behind it through the same sender,
    %% so once we see it here we're good.
    %% The snapshot below doesn't include this membership, so reconciliation has to remove it.
    StalePid = syn_test_suite_helper:start_process(SlaveNode1),
    StaleMeta = {recipient, self(), stale_meta},
    ok = rpc:call(SlaveNode1, syn, join, [scope_reconcile, "stale-group", StalePid, StaleMeta]),
    syn_test_suite_helper:assert_wait(
        [{StalePid, StaleMeta}],
        fun() -> syn:members(scope_reconcile, "stale-group") end
    ),

    FreshPid = syn_test_suite_helper:start_process(SlaveNode1),
    FreshMeta = {recipient, self(), fresh_meta},
    RemoteSnapshot = [{"fresh-group", FreshPid, FreshMeta, 2}],

    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_pg_scope_reconcile]),
    true = is_pid(RemoteScopePid),
    syn_pg_scope_reconcile ! {'3.5', ack_sync, RemoteScopePid, RemoteSnapshot},

    syn_test_suite_helper:assert_wait(
        [],
        fun() -> syn:members(scope_reconcile, "stale-group") end
    ),
    syn_test_suite_helper:assert_wait(
        [{FreshPid, FreshMeta}],
        fun() -> syn:members(scope_reconcile, "fresh-group") end
    ),
    syn_test_suite_helper:assert_wait(
        0,
        fun() -> syn:member_count(scope_reconcile, "stale-group", SlaveNode1) end
    ),
    syn_test_suite_helper:assert_wait(
        1,
        fun() -> syn:member_count(scope_reconcile, "fresh-group", SlaveNode1) end
    ),
    syn_test_suite_helper:assert_received_messages([
        {on_process_joined, LocalNode, scope_reconcile, "stale-group", StalePid, stale_meta, normal},
        {on_process_left, LocalNode, scope_reconcile, "stale-group", StalePid, stale_meta,
            {syn_remote_scope_node_up, scope_reconcile, SlaveNode1}},
        {on_process_joined, LocalNode, scope_reconcile, "fresh-group", FreshPid, fresh_meta,
            {syn_remote_scope_node_up, scope_reconcile, SlaveNode1}}
    ]).

three_nodes_ack_sync_reconciles_large_pg_snapshot(Config) ->
    %% Reconciliation checks every membership already held for the remote node against the
    %% incoming snapshot. A list based membership test makes that check quadratic, which blocks
    %% the scope process (and every join on this node) when an ack_sync comes in while we still
    %% hold that peer's memberships, e.g. when a node that connects during scope startup gets
    %% discovered twice.
    %% The cost is asserted in reductions so that the bound does not depend on the machine.

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),

    ok = syn:start(),
    ok = rpc:call(SlaveNode1, syn, start, []),
    ok = syn:add_node_to_scopes([scope_reconcile_large]),
    ok = rpc:call(SlaveNode1, syn, add_node_to_scopes, [[scope_reconcile_large]]),

    syn_test_suite_helper:assert_scope_subcluster(pg, node(), scope_reconcile_large, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg, SlaveNode1, scope_reconcile_large, [node()]),

    %% the slave replies to discovery with its own (empty) ack_sync, which would wipe the memberships
    %% added below if it got here after them. A join on the slave goes out right behind it through
    %% the same sender, so once we see it here we're good.
    %% The snapshot below doesn't include this membership, so reconciliation has to remove it.
    StalePid = syn_test_suite_helper:start_process(SlaveNode1),
    ok = rpc:call(SlaveNode1, syn, join, [scope_reconcile_large, "stale-group", StalePid, stale_meta]),
    syn_test_suite_helper:assert_wait(
        [{StalePid, stale_meta}],
        fun() -> syn:members(scope_reconcile_large, "stale-group") end
    ),

    %% a single process in every group is enough: the pid table is keyed on {Pid, GroupName},
    %% so this costs the same as one process per group
    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    EntryCount = 10000,
    GroupNames = [{group, I} || I <- lists:seq(1, EntryCount)],
    lists:foreach(fun(GroupName) ->
        add_to_local_table(scope_reconcile_large, GroupName, Pid, meta, 1, undefined)
    end, GroupNames),

    %% the last membership carries a new meta, so that waiting for it means the whole snapshot was applied
    LastGroupName = lists:last(GroupNames),
    Snapshot = [{GroupName, Pid, meta, 2} || GroupName <- lists:droplast(GroupNames)]
        ++ [{LastGroupName, Pid, applied_meta, 2}],

    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_pg_scope_reconcile_large]),
    true = is_pid(RemoteScopePid),
    ScopePid = whereis(syn_pg_scope_reconcile_large),
    {reductions, ReductionsBefore} = erlang:process_info(ScopePid, reductions),

    ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},

    syn_test_suite_helper:assert_wait(
        [{Pid, applied_meta}],
        fun() -> syn:members(scope_reconcile_large, LastGroupName) end
    ),
    {reductions, ReductionsAfter} = erlang:process_info(ScopePid, reductions),
    Reductions = ReductionsAfter - ReductionsBefore,
    ct:pal("reconciled and applied a snapshot of ~p memberships in ~p reductions", [EntryCount, Reductions]),

    %% the stale membership is gone and nothing else was dropped
    [] = syn:members(scope_reconcile_large, "stale-group"),
    EntryCount = syn:group_count(scope_reconcile_large, SlaveNode1),

    %% applying the snapshot is a few dozen reductions per membership, a quadratic reconciliation
    %% adds about EntryCount / 2 per membership: keep EntryCount well above 2x the bound or this
    %% stops catching it
    case Reductions < EntryCount * 200 of
        true -> ok;
        false -> ct:fail("reconciliation took ~p reductions for ~p memberships", [Reductions, EntryCount])
    end.

three_nodes_stale_snapshot_does_not_undo_remote_join(Config) ->
    %% joining a process that lives on the slave returns once our scope has applied it, after
    %% an older snapshot from the slave still sitting in its queue, so that snapshot can't undo it

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),

    %% hold the slave's snapshot back in this node's scope mailbox, then join
    {RemoteScopePid, Snapshot} = get_remote_snapshot(SlaveNode1, syn_pg_scope_stale),
    ok = sys:suspend(ScopePid),
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:join(scope_stale, "group", Pid, meta) end),

    %% the slave has it, the call waits for our scope
    wait_for_message_queue_len(ScopePid, 2),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    [{Pid, meta}] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]),
    [] = syn:members(scope_stale, "group"),
    ok = sys:resume(ScopePid),

    ok = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    [{Pid, meta}] = syn:members(scope_stale, "group"),
    [{Pid, meta}] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]).

three_nodes_stale_snapshot_does_not_undo_remote_leave(Config) ->
    %% removing a process that lives on the slave from a group returns once our scope has applied it,
    %% after an older snapshot from the slave still sitting in its queue, so that snapshot can't bring it back

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    ok = syn:join(scope_stale, "group", Pid, meta),

    %% hold the slave's snapshot back in our scope's queue, then leave
    {RemoteScopePid, Snapshot} = get_remote_snapshot(SlaveNode1, syn_pg_scope_stale),
    [{"group", Pid, meta, _}] = Snapshot,
    ok = sys:suspend(ScopePid),
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:leave(scope_stale, "group", Pid) end),
    wait_for_message_queue_len(ScopePid, 2),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    ok = sys:resume(ScopePid),

    ok = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    [] = syn:members(scope_stale, "group"),
    [] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]).

three_nodes_late_leave_does_not_undo_remote_join(Config) ->
    %% the slave removes its process from a group and we add it again right after: the slave sends the result of our
    %% join after the leave it sent before, so the leave reaches our scope first and can't remove the member

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    ok = syn:join(scope_stale, "group", Pid, meta),

    %% the slave's sender holds its leave, then the join's broadcast to the other nodes and its result for us
    SlaveScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_pg_scope_stale]),
    Sender = (rpc:call(SlaveNode1, sys, get_state, [SlaveScopePid]))#state.sender_pid,
    Resume = syn_test_suite_helper:pause_process(Sender),
    ok = rpc:call(SlaveNode1, syn, leave, [scope_stale, "group", Pid]),
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:join(scope_stale, "group", Pid, new_meta) end),
    wait_for_message_queue_len(Sender, 3),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    Resume(),

    ok = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    [{Pid, new_meta}] = syn:members(scope_stale, "group"),
    [{Pid, new_meta}] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]).

three_nodes_scope_down_does_not_undo_remote_join(Config) ->
    %% the scope process of the slave restarts while ours is busy, and we add a process of the slave to a group:
    %% the old scope's DOWN, and the new one's snapshot sent before our call, are in our queue before the join,
    %% so they can't remove it

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),

    %% restart the slave's scope process, its new one discovers us
    ok = sys:suspend(ScopePid),
    OldRemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_pg_scope_stale]),
    syn_test_suite_helper:kill_process(OldRemoteScopePid),
    wait_for_message_queue_len(ScopePid, 2),
    %% and sends us its snapshot, without the member
    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_pg_scope_stale]),
    RemoteScopePid ! {'3.5', discover, ScopePid},
    wait_for_message_queue_len(ScopePid, 3),
    CallRef = syn_test_suite_helper:run_async(fun() -> syn:join(scope_stale, "group", Pid, meta) end),
    wait_for_message_queue_len(ScopePid, 4),
    syn_test_suite_helper:assert_async_waiting(CallRef),
    ok = sys:resume(ScopePid),

    ok = syn_test_suite_helper:wait_async(CallRef),
    _ = sys:get_state(ScopePid),
    [{Pid, meta}] = syn:members(scope_stale, "group"),
    syn_test_suite_helper:assert_scope_subcluster(pg, node(), scope_stale, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg, SlaveNode1, scope_stale, [node()]),
    [{Pid, meta}] = syn:members(scope_stale, "group"),
    [{Pid, meta}] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]).

three_nodes_remote_join_from_scope_process(Config) ->
    %% code running in our scope process, like a callback, can't wait for that process to apply the result of
    %% a call for a process of the slave: the slave replies to it right away, and our scope process applies
    %% the result after everything the slave sent it before

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    TestPid = self(),

    %% the result is applied once the scope process is done with the callback
    _ = sys:replace_state(ScopePid, fun(State) ->
        Result = syn:join(scope_stale, "group", Pid, meta),
        TestPid ! {joined, Result, syn:members(scope_stale, "group")},
        State
    end),
    {ok, []} = receive {joined, Joined, MembersInCallback} -> {Joined, MembersInCallback} end,
    syn_test_suite_helper:assert_wait(
        [{Pid, meta}],
        fun() -> syn:members(scope_stale, "group") end
    ),
    [{Pid, meta}] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]),

    %% an older snapshot of the slave waits in the queue of our scope process, then it leaves
    {RemoteScopePid, Snapshot} = get_remote_snapshot(SlaveNode1, syn_pg_scope_stale),
    ok = sys:suspend(ScopePid),
    ScopePid ! {'3.5', ack_sync, RemoteScopePid, Snapshot},
    _ = sys:replace_state(ScopePid, fun(State) ->
        TestPid ! {left, syn:leave(scope_stale, "group", Pid)},
        State
    end),
    ok = receive {left, Left} -> Left end,
    wait_for_message_queue_len(ScopePid, 2),
    ok = sys:resume(ScopePid),
    _ = sys:get_state(ScopePid),
    [] = syn:members(scope_stale, "group"),
    [] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]).

three_nodes_remote_join_from_another_scope_process(Config) ->
    %% code running in a scope process, like a callback of our registry scope, can't wait for another scope process
    %% either: the slave replies to it right away, also when our pg scope process is busy

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),
    RegistryScopePid = whereis(syn_registry_scope_stale),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    TestPid = self(),
    ok = sys:suspend(ScopePid),
    _ = sys:replace_state(RegistryScopePid, fun(State) ->
        TestPid ! {joined, syn:join(scope_stale, "group", Pid, meta)},
        State
    end),
    ok = receive {joined, Joined} -> Joined end,
    ok = sys:resume(ScopePid),
    syn_test_suite_helper:assert_wait(
        [{Pid, meta}],
        fun() -> syn:members(scope_stale, "group") end
    ),
    [{Pid, meta}] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]).

three_nodes_remote_join_from_hidden_node(_Config) ->
    %% a hidden node takes no part in syncing: its call for a process of ours works, but the two nodes don't take each
    %% other in, so neither has the members the other adds

    ok = syn:start(),
    ok = syn:add_node_to_scopes([scope_hidden]),
    {PeerPid, HiddenNode} = start_hidden_node(syn_hidden_pg, scope_hidden),
    try
        Pid = syn_test_suite_helper:start_process(),
        ok = rpc:call(HiddenNode, syn, join, [scope_hidden, "group", Pid, meta]),
        [{Pid, meta}] = syn:members(scope_hidden, "group"),
        HiddenPid = syn_test_suite_helper:start_process(HiddenNode),
        ok = rpc:call(HiddenNode, syn, join, [scope_hidden, "group", HiddenPid, meta]),
        [] = syn:subcluster_nodes(pg, scope_hidden),
        [] = rpc:call(HiddenNode, syn, subcluster_nodes, [pg, scope_hidden]),
        [{HiddenPid, meta}] = rpc:call(HiddenNode, syn, members, [scope_hidden, "group"]),
        [{Pid, meta}] = syn:members(scope_hidden, "group")
    after
        peer:stop(PeerPid)
    end.

three_nodes_remote_join_with_undiscovered_node(Config) ->
    %% the slave gets our call before discovering us, and we haven't discovered it either: it sends us its data
    %% before the result, as for a discover, so we already have the member when the call returns

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),
    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_pg_scope_stale]),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),

    %% the scope processes forget each other
    forget_scope(SlaveNode1, RemoteScopePid, node()),
    forget_scope(node(), ScopePid, SlaveNode1),
    syn_test_suite_helper:assert_scope_subcluster(pg, node(), scope_stale, []),
    syn_test_suite_helper:assert_scope_subcluster(pg, SlaveNode1, scope_stale, []),

    ok = syn:join(scope_stale, "group", Pid, meta),
    [{Pid, meta}] = syn:members(scope_stale, "group"),
    syn_test_suite_helper:assert_scope_subcluster(pg, node(), scope_stale, [SlaveNode1]),
    syn_test_suite_helper:assert_scope_subcluster(pg, SlaveNode1, scope_stale, [node()]),
    [{Pid, meta}] = rpc:call(SlaveNode1, syn, members, [scope_stale, "group"]).

three_nodes_clock_going_backwards(Config) ->
    %% times come from the clock of each node, which can step backwards: what a node sends about
    %% its own processes is applied in the order it arrives, whatever the time

    SlaveNode1 = proplists:get_value(syn_slave_1, Config),
    ScopePid = start_scope_stale(SlaveNode1),
    RemoteScopePid = rpc:call(SlaveNode1, erlang, whereis, [syn_pg_scope_stale]),

    Pid = syn_test_suite_helper:start_process(SlaveNode1),
    ScopePid ! {'3.5', sync_join, RemoteScopePid, "group", Pid, old, 200, normal},
    ScopePid ! {'3.5', sync_join, RemoteScopePid, "group", Pid, new, 100, normal},
    _ = sys:get_state(ScopePid),
    [{Pid, new}] = syn:members(scope_stale, "group").

%% ===================================================================
%% Internal
%% ===================================================================
add_to_local_table(Scope, GroupName, Pid, Meta, Time, MRef) ->
    TableByName = syn_backbone:get_table_name(syn_pg_by_name, Scope),
    TableByPid = syn_backbone:get_table_name(syn_pg_by_pid, Scope),
    syn_pg:add_to_local_table(GroupName, Pid, Meta, Time, MRef, TableByName, TableByPid).

subscriber_loop(TestPid, TestMessage) ->
    receive
        TestMessage ->
            TestPid ! {done, self()},
            subscriber_loop(TestPid, TestMessage)
    end.

recipient_loop() ->
    receive
        {syn_multi_call, TestMessage, Caller, Meta} ->
            syn:multi_call_reply(Caller, {reply, TestMessage, self(), Meta}),
            recipient_loop()
    end.

%% the scope process on Node, and the data it would send in an ack_sync right now
get_remote_snapshot(Node, ScopeProcessName) ->
    RemoteScopePid = rpc:call(Node, erlang, whereis, [ScopeProcessName]),
    State = rpc:call(Node, sys, get_state, [RemoteScopePid]),
    {ok, Snapshot} = rpc:call(Node, syn_pg, get_local_data, [State]),
    {RemoteScopePid, Snapshot}.

%% start syn and add scope_stale on this node and on Node, returns the scope process of this node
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

start_scope_stale(Node) ->
    ok = syn:start(),
    ok = rpc:call(Node, syn, start, []),
    ok = syn:add_node_to_scopes([scope_stale]),
    ok = rpc:call(Node, syn, add_node_to_scopes, [[scope_stale]]),
    syn_test_suite_helper:assert_scope_subcluster(pg, node(), scope_stale, [Node]),
    syn_test_suite_helper:assert_scope_subcluster(pg, Node, scope_stale, [node()]),
    whereis(syn_pg_scope_stale).

wait_for_message_queue_len(Pid, Len) ->
    syn_test_suite_helper:assert_wait(
        {message_queue_len, Len},
        fun() -> rpc:call(node(Pid), erlang, process_info, [Pid, message_queue_len]) end
    ).
