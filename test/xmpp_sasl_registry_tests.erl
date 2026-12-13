-module(xmpp_sasl_registry_tests).

-include_lib("eunit/include/eunit.hrl").

-export([mech_new/7, mech_step/2, format_error/1]).

mech_new(_Mech, _CB, _PlusDisabled, _Mechs, _UAId, _Host, _Callbacks) ->
    #{}.

mech_step(_State, _ClientIn) ->
    {ok, [{username, <<"user">>},
          {authzid, <<"user">>},
          {auth_module, test}]}.

format_error(_Reason) ->
    {'not-authorized', <<"test">>}.

registry_test() ->
    Mech = <<"X-TEST-GSSAPI">>,
    ?assertEqual({error, not_registered}, xmpp_sasl:unregister_mechanism(Mech)),
    ?assertNot(lists:member(Mech, xmpp_sasl:listmech())),
    ?assertEqual(ok, xmpp_sasl:register_mechanism(Mech, ?MODULE)),
    try
        ?assert(lists:member(Mech, xmpp_sasl:listmech())),
        ?assertMatch(#{Mech := ?MODULE},
                     xmpp_sasl:registered_mechanisms()),
        State = xmpp_sasl:server_new(<<"example.com">>,
                                     fun(_) -> undefined end,
                                     fun(_, _, _) -> false end,
                                     fun(_, _, _, _, _) -> false end,
                                     undefined),
        ?assertMatch({ok, [{username, <<"user">>} | _]},
                     xmpp_sasl:server_start(State, Mech, <<>>, none,
                                            false, [Mech], undefined))
    after
        ?assertEqual(ok, xmpp_sasl:unregister_mechanism(Mech))
    end,
    ?assertNot(lists:member(Mech, xmpp_sasl:listmech())).

bad_module_test() ->
    ?assertMatch({error, {module_not_found, _, _}},
                 xmpp_sasl:register_mechanism(<<"X-NO-SUCH">>, no_such_module)),
    ?assertMatch({error, {badarg, _, _}},
                 xmpp_sasl:register_mechanism("not-a-binary", ?MODULE)).
