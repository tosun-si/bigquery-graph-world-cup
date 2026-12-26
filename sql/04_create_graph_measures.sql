CREATE OR REPLACE PROPERTY GRAPH fifa_world_cup_2026.world_cup_graph_measures
  NODE TABLES (
    fifa_world_cup_2026.players AS Player
      KEY (player_name, team)
      LABEL Player
      PROPERTIES (
        player_name, player_search_name, team, position, club, club_country, age_at_tournament,
        goals, assists, minutes_played, matches_played,
        MEASURE(SUM(goals)) AS total_goals OPTIONS (description = 'Tournament goals, own goals excluded.'),
        MEASURE(SUM(assists)) AS total_assists,
        MEASURE(COUNT(player_name)) AS player_count
      ),
    fifa_world_cup_2026.teams AS Team
      KEY (team)
      LABEL Team
      PROPERTIES (
        team, fifa_code, confederation, stage_reached, goals_for, goals_against,
        MEASURE(SUM(goals_for)) AS team_goals_for,
        MEASURE(COUNT(fifa_code)) AS team_count
      ),
    fifa_world_cup_2026.matches AS Match
      KEY (match_id)
      LABEL Match
      PROPERTIES (
        match_id, match_date, stage, stage_order, home_team, away_team, home_score, away_score, winner, attendance, referee,
        MEASURE(SUM(home_score + away_score)) AS match_goals,
        MEASURE(SUM(attendance)) AS total_attendance,
        MEASURE(COUNT(match_id)) AS match_count
      ),
    fifa_world_cup_2026.player_matches AS Appearance
      KEY (player_name, team, match_id)
      LABEL Appearance
      PROPERTIES (
        player_name, team, match_id, stage, stage_order, opponent, started, minutes_played, goals, yellow_cards, red_cards, result,
        MEASURE(SUM(goals)) AS appearance_goals,
        MEASURE(SUM(minutes_played)) AS appearance_minutes,
        MEASURE(COUNT(match_id)) AS appearance_count
      )
  )
  EDGE TABLES (
    fifa_world_cup_2026.player_matches AS AppearanceOfPlayer
      KEY (player_name, team, match_id)
      SOURCE KEY (player_name, team, match_id) REFERENCES Appearance (player_name, team, match_id)
      DESTINATION KEY (player_name, team) REFERENCES Player (player_name, team)
      LABEL OF_PLAYER NO PROPERTIES,
    fifa_world_cup_2026.player_matches AS AppearanceInMatch
      KEY (player_name, team, match_id)
      SOURCE KEY (player_name, team, match_id) REFERENCES Appearance (player_name, team, match_id)
      DESTINATION KEY (match_id) REFERENCES Match (match_id)
      LABEL IN_MATCH NO PROPERTIES,
    fifa_world_cup_2026.players AS PlayerOfTeam
      KEY (player_name, team)
      SOURCE KEY (player_name, team) REFERENCES Player (player_name, team)
      DESTINATION KEY (team) REFERENCES Team (team)
      LABEL MEMBER_OF NO PROPERTIES
  );
