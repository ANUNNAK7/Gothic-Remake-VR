"""Replay the predicate's actual tag and montage sets against audience cases."""
import re
from pathlib import Path


build = Path(__file__).resolve().parents[1]
src = (build / 'native/GothicVRBridge/Script/GothicVRLuteProtection.as').read_text(encoding='utf-8')
tags = set(re.findall(r'N\.HasGameplayTag\(GameplayTag::(\w+)\)', src))
clips = set(re.findall(r'Clip != n"(.*?)"', src))
assert 'N.IsInCombat() || N.IsInConversation()' in src
assert all(token in src for token in ('N.IsDead()', 'N.IsDefeated()', 'N.GetWorld() != Hero.GetWorld()', '!IsValid(N.CharacterState)'))
assert all(token not in src for token in ('IsHostileTowards(', 'IsSpeaking(', 'GetVelocity(', 'IsSitting(', 'IsDoingAnyInteraction('))


def eligible(tag='', montage=''):
    return not any(tag == parent or tag.startswith(parent + '_') for parent in tags) and montage not in clips


for tag in ('State_Smalltalk', 'State_AmbientConversation', 'Action_Ambient_Cook_Cauldron',
            'Action_Crafting_Cook_Pan', 'Action_Crafting_Cook_Cauldron', 'Action_Ambient_RoastScavenger',
            'Action_Ambient_FillCauldron', 'State_PartOfCinematic', 'State_Ragdoll'):
    assert not eligible(tag), tag
for tag in ('Smalltalk_Offering', 'Action_Ambient_WaitSmalltalk', 'Action_Interact_Sit', 'Action_Ambient_Eat',
            'Action_Crafting_Forge', 'State_Carrying', 'Action_Ambient_Shout', 'Action_Ambient_WarmHands'):
    assert eligible(tag), tag
for clip in ('Man_Digger_Cook_Pan_Montage', 'Woman_Campfire_Montage',
             'Man_Interact_Cauldron_Montage', 'Man_Digger_Cook_Rotisserie_Montage'):
    assert not eligible(montage=clip), clip
assert eligible(montage='Man_Digger_WarmHands_Montage')
print('PASS: combat, conversation participants, cooking assets and lifecycle exclusions; routine listeners admitted')
