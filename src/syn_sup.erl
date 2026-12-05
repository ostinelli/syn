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
-module(syn_sup).
-behaviour(supervisor).

%% API
-export([start_link/0]).
-export([node_scopes/0, add_node_to_scope/1]).
-export([validate_scopes/0]).

%% supervisor callbacks
-export([init/1]).

%% includes
-include("syn.hrl").

-include_lib("kernel/include/logger.hrl").

%% ===================================================================
%% API
%% ===================================================================
-spec start_link() -> {ok, pid()} | {already_started, pid()} | shutdown.
start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

-spec node_scopes() -> [atom()].
node_scopes() ->
    [Scope || {Scope, _Options} <- scopes_with_options()].

%% The Scopes of the `scopes' key are checked before Syn starts them, so that it doesn't run a Scope without its
%% event handler.
-spec validate_scopes() -> ok | {error, Reason :: term()}.
validate_scopes() ->
    try
        lists:foldl(fun({Scope, Options}, Scopes) ->
            ok = validate_scope_options(Scope, Options),
            case lists:member(Scope, Scopes) of
                true -> error({duplicate_scope, Scope});
                false -> [Scope | Scopes]
            end
        end, [], scopes_with_options()),
        ok
    catch error:Reason ->
        {error, Reason}
    end.

%% A Scope given by its name alone is added if the node isn't in it, whatever its options are.
%% A Scope given with options that the node is in with other options is an error: its event handler is set when it
%% starts, and stays the same for as long as the Scope runs.
-spec add_node_to_scope(Scope :: atom() | {Scope :: atom(), Options :: syn_scope_options()}) -> ok.
add_node_to_scope(Scope) when is_atom(Scope) ->
    add_node_to_scope(Scope, any);
add_node_to_scope({Scope, Options}) when is_atom(Scope) ->
    ok = validate_scope_options(Scope, Options),
    add_node_to_scope(Scope, Options);
add_node_to_scope(ScopeEntry) ->
    error({invalid_scope, ScopeEntry}).

-spec add_node_to_scope(Scope :: atom(), Options :: syn_scope_options() | any) -> ok.
add_node_to_scope(Scope, Options) ->
    case lists:keyfind(Scope, 1, scopes_with_options()) of
        {Scope, SavedOptions} when Options =:= any; Options =:= SavedOptions ->
            %% nothing to do
            ok;

        _ ->
            %% the supervisor is the one that knows which Scopes run, and with which options
            StartOptions = case Options of
                any -> #{};
                _ -> Options
            end,
            case supervisor:start_child(?MODULE, child_spec(Scope, StartOptions)) of
                {ok, _} ->
                    save_running_scopes(),
                    ?LOG_NOTICE(#{event => scope_added, scope => Scope}),
                    ok;

                {error, {already_started, _}} ->
                    case lists:keyfind(Scope, 1, running_scopes()) of
                        {Scope, RunningOptions} when Options =:= any; Options =:= RunningOptions ->
                            save_running_scopes();

                        {Scope, RunningOptions} ->
                            error({scope_options_mismatch, Scope, RunningOptions})
                    end;

                {error, Reason} ->
                    error({scope_not_started, Scope, Reason})
            end
    end.

%% ===================================================================
%% Callbacks
%% ===================================================================
-spec init([]) ->
    {ok, {{supervisor:strategy(), non_neg_integer(), pos_integer()}, [supervisor:child_spec()]}}.
init([]) ->
    %% backbone
    BackboneChildSpec = #{
        id => syn_backbone,
        start => {syn_backbone, start_link, []},
        type => worker,
        shutdown => 10000,
        restart => permanent,
        modules => [syn_backbone]
    },

    %% build children
    Children = [BackboneChildSpec] ++
        %% add scopes sup
        lists:foldl(fun({Scope, Options}, Acc) ->
            %% add to specs
            [child_spec(Scope, Options) | Acc]
        end, [], scopes_with_options()),

    %% return
    {ok, {{rest_for_one, 10, 10}, Children}}.

%% ===================================================================
%% Internals
%% ===================================================================
%% The `scopes' key of the environment holds a Scope as its name, or as `{Scope, Options}' when it has options.
-spec scopes_with_options() -> [{Scope :: atom(), Options :: syn_scope_options()}].
scopes_with_options() ->
    lists:map(fun
        (Scope) when is_atom(Scope) ->
            {Scope, #{}};

        ({Scope, Options}) when is_atom(Scope) ->
            {Scope, Options};

        (ScopeEntry) ->
            error({invalid_scope, ScopeEntry})
    end, application:get_env(syn, scopes, [])).

%% The Scopes that the supervisor runs, the last one started first.
-spec running_scopes() -> [{Scope :: atom(), Options :: syn_scope_options()}].
running_scopes() ->
    lists:filtermap(fun
        ({{syn_scope_sup, _} = Id, _, _, _}) ->
            {ok, #{start := {_, _, [Scope, Options]}}} = supervisor:get_childspec(?MODULE, Id),
            {true, {Scope, Options}};

        (_) ->
            false
    end, supervisor:which_children(?MODULE)).

%% Saves the Scopes that run to the environment, for the supervisor to start them again if it restarts.
%% Calls made at the same time can write over each other, the later one with a list that lacks the Scope of the
%% earlier one. Each call checks what it wrote against the Scopes that run and writes again if they differ, so that
%% the last write is one that has them all.
-spec save_running_scopes() -> ok.
save_running_scopes() ->
    Scopes = [scope_entry(Scope, Options) || {Scope, Options} <- running_scopes()],
    ok = application:set_env(syn, scopes, Scopes),
    case [scope_entry(Scope, Options) || {Scope, Options} <- running_scopes()] of
        Scopes -> ok;
        _ -> save_running_scopes()
    end.

-spec scope_entry(Scope :: atom(), Options :: syn_scope_options()) ->
    Scope :: atom() | {Scope :: atom(), Options :: syn_scope_options()}.
scope_entry(Scope, Options) when map_size(Options) =:= 0 -> Scope;
scope_entry(Scope, Options) -> {Scope, Options}.

%% The module has to be loaded: a Scope whose module is missing would skip every callback and resolve its conflicts
%% with the default rule.
-spec validate_scope_options(Scope :: atom(), Options :: term()) -> ok.
validate_scope_options(Scope, Options) when is_map(Options) ->
    case maps:to_list(Options) of
        [] ->
            ok;

        [{event_handler, Module}] when is_atom(Module), Module =/= undefined ->
            case syn_event_handler:is_event_handler_loaded(Module) of
                true -> ok;
                false -> error({event_handler_not_loaded, Scope, Module})
            end;

        _ ->
            error({invalid_scope_options, Scope, Options})
    end;
validate_scope_options(Scope, Options) ->
    error({invalid_scope_options, Scope, Options}).

-spec child_spec(Scope :: atom(), Options :: syn_scope_options()) -> supervisor:child_spec().
child_spec(Scope, Options) ->
    #{
        id => {syn_scope_sup, Scope},
        start => {syn_scope_sup, start_link, [Scope, Options]},
        type => supervisor,
        shutdown => 10000,
        restart => permanent,
        modules => [syn_scope_sup]
    }.
