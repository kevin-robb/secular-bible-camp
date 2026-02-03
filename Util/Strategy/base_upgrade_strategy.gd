class_name BaseUpgradeStrategy
extends Resource

###########################################
# Strategy Relevant Code:
# This is the base strategy that the base bullet strategy inherits from.
# Bullet upgrades will then inherit from that class.
# Non-bullet upgrades (e.g., player health) will inherit this directly.
#
# Child classes MUST define a const upgrade_text
###########################################
