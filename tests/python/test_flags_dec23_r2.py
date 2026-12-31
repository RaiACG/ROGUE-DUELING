"""Flags of Dec 23 (r2): a relic that waits for the Standby Phase tests its condition again when it resolves."""


def test_standby_once_checks_its_condition_again_when_it_resolves():
    # flag 340dcb6a: Overwhelming Power took the only Blue-Eyes in the Deck in the same Standby Phase, then My Pride and
    # Soul's operation summoned nil (a script error). The operation must test the condition again and wait if it fails.
    import approved_relic_effects as a

    lua = a.standby_once("COND()", "OP()")
    op = lua.split("e:SetOperation(", 1)[1]
    assert op.index("COND()") < op.index("done=true") < op.index("OP()")
    assert "if done or not (COND()) then return end" in a.my_pride_and_soul().replace(
        "Duel.GetLocationCount(0,LOCATION_MZONE)>0 and Duel.IsExistingMatchingCard(eyes,0,LOCATION_DECK,0,1,nil,e,tp)", "COND()"
    )
