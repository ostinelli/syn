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
    application:get_env(syn, scopes, []).

-spec add_node_to_scope(Scope :: atom()) -> ok.
add_node_to_scope(Scope) when is_atom(Scope) ->
    case lists:member(Scope, node_scopes()) of
        true ->
            %% nothing to do
            ok;

        false ->
            %% the supervisor is the one that knows which Scopes run
            case supervisor:start_child(?MODULE, child_spec(Scope)) of
                {ok, _} ->
                    save_running_scopes(),
                    ?LOG_NOTICE(#{event => scope_added, scope => Scope}),
                    ok;

                {error, {already_started, _}} ->
                    save_running_scopes();

                {error, Reason} ->
                    error({scope_not_started, Scope, Reason})
            end
    end.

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
        lists:foldl(fun(Scope, Acc) ->
            %% add to specs
            [child_spec(Scope) | Acc]
        end, [], node_scopes()),

    %% return
    {ok, {{rest_for_one, 10, 10}, Children}}.

%% ===================================================================
%% Internals
%% ===================================================================
%% The Scopes that the supervisor runs, the last one started first.
-spec running_scopes() -> [Scope :: atom()].
running_scopes() ->
    [Scope || {{syn_scope_sup, Scope}, _, _, _} <- supervisor:which_children(?MODULE)].

%% Saves the Scopes that run to the environment, for the supervisor to start them again if it restarts.
%% Calls made at the same time can write over each other, the later one with a list that lacks the Scope of the
%% earlier one. Each call checks what it wrote against the Scopes that run and writes again if they differ, so that
%% the last write is one that has them all.
-spec save_running_scopes() -> ok.
save_running_scopes() ->
    Scopes = running_scopes(),
    ok = application:set_env(syn, scopes, Scopes),
    case running_scopes() of
        Scopes -> ok;
        _ -> save_running_scopes()
    end.

-spec child_spec(Scope :: atom()) -> supervisor:child_spec().
child_spec(Scope) ->
    #{
        id => {syn_scope_sup, Scope},
        start => {syn_scope_sup, start_link, [Scope]},
        type => supervisor,
        shutdown => 10000,
        restart => permanent,
        modules => [syn_scope_sup]
    }.
