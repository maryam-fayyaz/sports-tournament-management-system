SET LINESIZE 2000
SET PAGESIZE 1000
SET TRIMOUT ON
SET TRIMSPOOL ON
SET FEEDBACK ON
SET HEADING ON
COLUMN user_id FORMAT 9999
COLUMN username FORMAT A15
COLUMN password FORMAT A20
COLUMN email FORMAT A30
COLUMN role FORMAT A20

-- CREATE PROJECT USER
CREATE USER tournament_project IDENTIFIED BY project123;
GRANT CONNECT, RESOURCE TO tournament_project;

-- CREATE SEQUENCES
CREATE SEQUENCE seq_user START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_audience START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_coach START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_tournament START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_venue START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_score START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_ticket START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_schedule START WITH 1 INCREMENT BY 1;

-- CREATE TABLES
CREATE TABLE "User" (
    user_id    NUMBER PRIMARY KEY,
    username   VARCHAR2(50) NOT NULL,
    password   VARCHAR2(50) NOT NULL,
    email      VARCHAR2(100) NOT NULL,
    role       VARCHAR2(30) NOT NULL,
    CONSTRAINT chk_user_role
        CHECK (role IN ('ADMIN','TOURNAMENT_MANAGER','TEAM_MANAGER','COACH','SCORER','AUDIENCE','PLAYER'))
);

CREATE TABLE Audience (
    audience_id NUMBER PRIMARY KEY,
    user_id     NUMBER NOT NULL UNIQUE,
    phone       VARCHAR2(20)
);

CREATE TABLE Coach (
    coach_id NUMBER PRIMARY KEY,
    user_id  NUMBER NOT NULL UNIQUE,
    experience NUMBER(2),
    specialization VARCHAR2(30)
);

CREATE TABLE MatchOfficial (
    match_id NUMBER NOT NULL,
    user_id  NUMBER NOT NULL,
    role     VARCHAR2(30) DEFAULT 'SCORER',
    CONSTRAINT pk_matchofficial PRIMARY KEY (match_id, user_id),
    CONSTRAINT chk_matchofficial_role CHECK (role = 'SCORER')
);

CREATE TABLE Tournament (
    tournament_id NUMBER PRIMARY KEY,
    name          VARCHAR2(100) NOT NULL,
    start_date    DATE NOT NULL,
    end_date      DATE NOT NULL,
    created_by    NUMBER NOT NULL,
    CONSTRAINT fk_tournament_user
        FOREIGN KEY (created_by)
        REFERENCES "User"(user_id),
    CONSTRAINT chk_tournament_dates
        CHECK (end_date >= start_date)
);

CREATE TABLE Venue (
    venue_id  NUMBER PRIMARY KEY,
    name      VARCHAR2(100) NOT NULL,
    location  VARCHAR2(150),
    capacity  NUMBER NOT NULL,
    CONSTRAINT chk_venue_capacity
        CHECK (capacity > 0)
);

CREATE TABLE Team (
    team_id NUMBER PRIMARY KEY,
    team_name VARCHAR2(100) NOT NULL,
    manager_id NUMBER NOT NULL,
    coach_id NUMBER NOT NULL,
    CONSTRAINT fk_team_manager FOREIGN KEY (manager_id) REFERENCES "User"(user_id),
    CONSTRAINT fk_team_coach    FOREIGN KEY (coach_id) REFERENCES "User"(user_id)
);

CREATE TABLE Matches (
    match_id      NUMBER PRIMARY KEY,
    tournament_id NUMBER NOT NULL,
    venue_id      NUMBER NOT NULL,
    match_date    DATE NOT NULL,
    status        VARCHAR2(30) DEFAULT 'SCHEDULED',
    CONSTRAINT fk_matches_tournament FOREIGN KEY (tournament_id) REFERENCES Tournament(tournament_id),
    CONSTRAINT fk_matches_venue      FOREIGN KEY (venue_id) REFERENCES Venue(venue_id)
);

CREATE TABLE MatchTeam (
    match_id NUMBER NOT NULL,
    team_id  NUMBER NOT NULL,
    CONSTRAINT pk_matchteam PRIMARY KEY (match_id, team_id),
    CONSTRAINT fk_mt_match FOREIGN KEY (match_id) REFERENCES Matches(match_id),
    CONSTRAINT fk_mt_team  FOREIGN KEY (team_id) REFERENCES Team(team_id)
);

CREATE TABLE Player (
    player_id   NUMBER PRIMARY KEY,
    user_id     NUMBER UNIQUE NOT NULL,
    team_id     NUMBER NOT NULL,
    jersey_no   NUMBER,
    position    VARCHAR2(50),
    CONSTRAINT fk_player_user FOREIGN KEY (user_id) REFERENCES "User"(user_id),
    CONSTRAINT fk_player_team FOREIGN KEY (team_id) REFERENCES Team(team_id)
);

CREATE TABLE PlayerStats (
    stats_id     NUMBER PRIMARY KEY,
    match_id     NUMBER NOT NULL,
    player_id    NUMBER NOT NULL,
    runs         NUMBER DEFAULT 0,
    fours        NUMBER DEFAULT 0,
    sixes        NUMBER DEFAULT 0,
    wickets      NUMBER DEFAULT 0,
    best_figures VARCHAR2(10),
    CONSTRAINT fk_ps_match  FOREIGN KEY (match_id) REFERENCES Matches(match_id),
    CONSTRAINT fk_ps_player FOREIGN KEY (player_id) REFERENCES Player(player_id),
    CONSTRAINT chk_runs CHECK (runs >= 0),
    CONSTRAINT chk_fours CHECK (fours >= 0),
    CONSTRAINT chk_sixes CHECK (sixes >= 0),
    CONSTRAINT chk_wickets CHECK (wickets >= 0)
);

CREATE TABLE TournamentTeam (
    tournament_id NUMBER NOT NULL,
    team_id       NUMBER NOT NULL,
    CONSTRAINT pk_tournamentteam PRIMARY KEY (tournament_id, team_id),
    CONSTRAINT fk_tt_tournament FOREIGN KEY (tournament_id) REFERENCES Tournament(tournament_id),
    CONSTRAINT fk_tt_team       FOREIGN KEY (team_id) REFERENCES Team(team_id)
);

CREATE TABLE Score (
    score_id   NUMBER PRIMARY KEY,
    match_id   NUMBER NOT NULL,
    team_id    NUMBER NOT NULL,
    total_runs NUMBER DEFAULT 0,
    wickets    NUMBER DEFAULT 0,
    CONSTRAINT fk_score_match FOREIGN KEY (match_id) REFERENCES Matches(match_id),
    CONSTRAINT fk_score_team  FOREIGN KEY (team_id) REFERENCES Team(team_id),
    CONSTRAINT uq_score_match_team UNIQUE (match_id, team_id)
);

CREATE TABLE TournamentVenue (
    tournament_id NUMBER NOT NULL,
    venue_id      NUMBER NOT NULL,
    CONSTRAINT pk_tournamentvenue PRIMARY KEY (tournament_id, venue_id),
    CONSTRAINT fk_tv_tournament FOREIGN KEY (tournament_id) REFERENCES Tournament(tournament_id),
    CONSTRAINT fk_tv_venue      FOREIGN KEY (venue_id) REFERENCES Venue(venue_id)
);

CREATE TABLE Ticket (
    ticket_id   NUMBER PRIMARY KEY,
    match_id    NUMBER NOT NULL,
    audience_id NUMBER NOT NULL,
    seat_no     VARCHAR2(10) NOT NULL,
    CONSTRAINT fk_ticket_match    FOREIGN KEY (match_id) REFERENCES Matches(match_id),
    CONSTRAINT fk_ticket_audience FOREIGN KEY (audience_id) REFERENCES Audience(audience_id)
);

CREATE TABLE ScheduleLog (
    log_id    NUMBER PRIMARY KEY,
    match_id  NUMBER NOT NULL,
    action    VARCHAR2(50),
    log_date  DATE DEFAULT SYSDATE,
    CONSTRAINT fk_schedulelog_match FOREIGN KEY (match_id) REFERENCES Matches(match_id)
);

-- INDEXES
CREATE INDEX idx_user_username ON "User"(username);
CREATE INDEX idx_user_email ON "User"(email);
CREATE INDEX idx_venue_name ON Venue(name);
CREATE INDEX idx_player_team ON Player(team_id);
CREATE INDEX idx_playerstats_match ON PlayerStats(match_id);
CREATE INDEX idx_ticket_match_seat ON Ticket(match_id, seat_no);
CREATE INDEX idx_ticket_match ON Ticket(match_id);

-- VIEWS
CREATE OR REPLACE VIEW AudienceBookingView AS
SELECT u.username AS audience_name, t.match_id, t.seat_no
FROM Audience a
JOIN "User" u ON a.user_id = u.user_id
JOIN Ticket t ON a.audience_id = t.audience_id;

CREATE OR REPLACE VIEW TournamentScheduleView AS
SELECT tr.name AS tournament_name, m.match_date, v.name AS venue, tm.team_id
FROM Tournament tr
JOIN Matches m ON tr.tournament_id = m.tournament_id
JOIN Venue v ON m.venue_id = v.venue_id
JOIN MatchTeam tm ON m.match_id = tm.match_id;

CREATE OR REPLACE VIEW MatchScoreView AS
SELECT m.match_id, p.team_id, SUM(ps.runs) AS total_runs, SUM(ps.wickets) AS total_wickets
FROM Matches m
JOIN PlayerStats ps ON m.match_id = ps.match_id
JOIN Player p ON ps.player_id = p.player_id
GROUP BY m.match_id, p.team_id;

CREATE OR REPLACE VIEW TeamRosterView AS
SELECT t.team_name, u1.username AS manager_name, u2.username AS coach_name, u3.username AS player_name, p.position, p.jersey_no
FROM Team t
JOIN "User" u1 ON t.manager_id = u1.user_id
JOIN "User" u2 ON t.coach_id = u2.user_id
JOIN Player p ON t.team_id = p.team_id
JOIN "User" u3 ON p.user_id = u3.user_id;

CREATE OR REPLACE VIEW PlayerPerformanceView AS
SELECT u.username AS player_name, ps.match_id, ps.runs, ps.wickets
FROM PlayerStats ps
JOIN Player p ON ps.player_id = p.player_id
JOIN "User" u ON p.user_id = u.user_id;

-- TRIGGERS
CREATE OR REPLACE TRIGGER trg_restrict_stats_to_scorer
BEFORE INSERT OR UPDATE ON PlayerStats
FOR EACH ROW
DECLARE
    v_role VARCHAR2(30);
BEGIN
    SELECT role INTO v_role FROM "User" WHERE username = SYS_CONTEXT('USERENV', 'SESSION_USER');
    IF v_role <> 'SCORER' THEN
        RAISE_APPLICATION_ERROR(-20001,'Only SCORER can enter or update player statistics');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_match_schedule_log
AFTER INSERT ON Matches
FOR EACH ROW
BEGIN
    INSERT INTO ScheduleLog VALUES (seq_schedule.NEXTVAL, :NEW.match_id, 'MATCH SCHEDULED', SYSDATE);
END;
/

CREATE OR REPLACE TRIGGER trg_prevent_match_delete
BEFORE DELETE ON Matches
FOR EACH ROW
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM PlayerStats WHERE match_id = :OLD.match_id;
    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20002,'Cannot delete match with existing statistics');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_prevent_duplicate_seat
BEFORE INSERT ON Ticket
FOR EACH ROW
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM Ticket
    WHERE match_id = :NEW.match_id AND seat_no = :NEW.seat_no;
    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20021,'Seat already booked for this match');
    END IF;
END;
/

-- INSERT VALUES 
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'maryam', 'Maryam@123', 'maryam@gmail.com', 'SCORER');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'iftikhar', 'Iftikhar@123', 'iftikhar@gmail.com', 'ADMIN');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'talat', 'Talat@123', 'talat@gmail.com', 'TOURNAMENT_MANAGER');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'mubeen', 'Mubeen@123', 'mubeen@gmail.com', 'TEAM_MANAGER');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'aud1','Aud1@123', 'aud1@gmail.com', 'AUDIENCE');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'aud2', 'Aud2@123', 'aud2@gmail.com', 'AUDIENCE');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'aud3', 'Aud3@123', 'aud3@gmail.com', 'AUDIENCE');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'aud4','Aud4@123', 'aud4@gmail.com', 'AUDIENCE');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'aud5','Aud5@123', 'aud5@gmail.com', 'AUDIENCE');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'coach1','Coach1@123', 'coach1@gmail.com', 'COACH');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'coach2', 'Coach2@123', 'coach2@gmail.com', 'COACH');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'coach3', 'Coach3@123', 'coach3@gmail.com', 'COACH');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'coach4','Coach4@123', 'coach4@gmail.com', 'COACH');
INSERT INTO "User" (user_id, username, password, email, role) VALUES (seq_user.NEXTVAL, 'coach5','Coach5@123', 'coach5@gmail.com', 'COACH');
INSERT INTO Audience (audience_id, user_id, phone) VALUES (seq_audience.NEXTVAL, 5, '0301-1111111');
INSERT INTO Audience (audience_id, user_id, phone) VALUES (seq_audience.NEXTVAL, 6, '0301-2222222');
INSERT INTO Audience (audience_id, user_id, phone) VALUES (seq_audience.NEXTVAL, 7, '0301-3333333');
INSERT INTO Audience (audience_id, user_id, phone) VALUES (seq_audience.NEXTVAL, 8, '0301-4444444');
INSERT INTO Coach (coach_id, user_id, experience, specialization) VALUES (seq_coach.NEXTVAL, 9, 5, 'Batting');
INSERT INTO Coach (coach_id, user_id, experience, specialization) VALUES (seq_coach.NEXTVAL, 10, 8, 'Bowling');
INSERT INTO Coach (coach_id, user_id, experience, specialization) VALUES (seq_coach.NEXTVAL, 11, 6, 'All-rounder');
INSERT INTO MatchOfficial (match_id, user_id, role) VALUES (2, 1, 'SCORER');
INSERT INTO MatchOfficial (match_id, user_id, role) VALUES (3, 9, 'SCORER');
INSERT INTO MatchOfficial (match_id, user_id, role) VALUES (4, 10, 'SCORER');

INSERT INTO Tournament  VALUES ( seq_tournament.NEXTVAL, 'National Cricket League', DATE '2025-02-01', DATE '2025-02-20',1);
INSERT INTO Tournament VALUES ( seq_tournament.NEXTVAL, 'University Sports Cup', DATE '2025-03-05', DATE '2025-03-25', 2);
INSERT INTO Venue VALUES ( seq_venue.NEXTVAL, 'Gaddafi Stadium', 'Lahore', 27000);
INSERT INTO Venue VALUES ( seq_venue.NEXTVAL, 'National Stadium', 'Karachi', 34000);
INSERT INTO Venue VALUES ( seq_venue.NEXTVAL, 'Rawalpindi Cricket Stadium', 'Rawalpindi', 15000);
INSERT INTO Venue VALUES ( seq_venue.NEXTVAL, 'Multan Cricket Stadium', 'Multan', 35000);

INSERT INTO Team VALUES (seq_team.NEXTVAL, 'Islamabad Eagles', 4, 9);
INSERT INTO Team VALUES (seq_team.NEXTVAL, 'Lahore Qalandars', 4, 10);
INSERT INTO Team VALUES (seq_team.NEXTVAL, 'Karachi Kings', 4, 11);
INSERT INTO Team VALUES (seq_team.NEXTVAL, 'Peshawar Zalmi', 4, 9);

INSERT INTO Matches VALUES (seq_match.NEXTVAL, 1, 1, DATE '2026-02-01', 'SCHEDULED');
INSERT INTO Matches VALUES (seq_match.NEXTVAL, 1, 2, DATE '2026-02-03', 'SCHEDULED');
INSERT INTO Matches VALUES (seq_match.NEXTVAL, 2, 3, DATE '2026-02-05', 'SCHEDULED');
INSERT INTO Matches VALUES (seq_match.NEXTVAL, 2, 1, DATE '2026-02-07', 'SCHEDULED');
INSERT INTO Matches VALUES (seq_match.NEXTVAL, 1, 2, DATE '2026-02-09', 'SCHEDULED');

INSERT INTO MatchTeam VALUES (1, 1);
INSERT INTO MatchTeam VALUES (1, 2);
INSERT INTO MatchTeam VALUES (2, 3);
INSERT INTO MatchTeam VALUES (2, 4);
INSERT INTO MatchTeam VALUES (3, 1);
INSERT INTO MatchTeam VALUES (3, 3);
INSERT INTO MatchTeam VALUES (4, 2);
INSERT INTO MatchTeam VALUES (4, 4);
INSERT INTO MatchTeam VALUES (5, 1);
INSERT INTO MatchTeam VALUES (5, 4);

INSERT INTO Player VALUES (1, 12, 1,  7,  'Batsman');
INSERT INTO Player VALUES (2, 13, 1, 11,  'Bowler');
INSERT INTO Player VALUES (3, 14, 1, 18,  'All-Rounder');
INSERT INTO Player VALUES (4, 15, 1, 25,  'Batsman');
INSERT INTO Player VALUES (5, 16, 1, 32,  'Bowler');
INSERT INTO Player VALUES (6, 17, 2, 9,  'Batsman');
INSERT INTO Player VALUES (7, 18, 2, 14, 'Bowler');
INSERT INTO Player VALUES (8, 19, 2, 22, 'All-Rounder');
INSERT INTO Player VALUES (9, 20, 2, 30, 'Batsman');
INSERT INTO Player VALUES (10,21, 2, 44, 'Bowler');
INSERT INTO Player VALUES (11,22, 3, 6,  'Batsman');
INSERT INTO Player VALUES (12,23, 3, 13, 'Bowler');
INSERT INTO Player VALUES (13,24, 3, 19, 'All-Rounder');
INSERT INTO Player VALUES (14,25, 3, 28, 'Batsman');
INSERT INTO Player VALUES (15,26, 3, 36, 'Bowler');
INSERT INTO Player VALUES (16,27, 4, 5,  'Batsman');
INSERT INTO Player VALUES (17,28, 4, 12, 'Bowler');
INSERT INTO Player VALUES (18,29, 4, 21, 'All-Rounder');
INSERT INTO Player VALUES (19,30, 4, 33, 'Batsman');
INSERT INTO Player VALUES (20,31, 4, 47, 'Bowler');


INSERT INTO PlayerStats VALUES (seq_stats.NEXTVAL, 1, 1, 45, 4, 2, 0, '0-0');
INSERT INTO PlayerStats VALUES (seq_stats.NEXTVAL, 1, 2, 30, 3, 1, 1, '1-25');
INSERT INTO PlayerStats VALUES (seq_stats.NEXTVAL, 1, 3, 10, 1, 0, 2, '2-18');
INSERT INTO PlayerStats VALUES (seq_stats.NEXTVAL, 1, 4, 75, 8, 4, 0, '0-0');
INSERT INTO PlayerStats VALUES (seq_stats.NEXTVAL, 1, 5, 0, 0, 0, 3, '3-22');

-- CREATE USERS AND GRANT PRIVILEGES
CREATE USER maryam IDENTIFIED BY maryam1234;
CREATE USER iftikhar IDENTIFIED BY iftikhar123;
CREATE USER talat IDENTIFIED BY talat123;
CREATE USER mubeen IDENTIFIED BY mubeen123;
CREATE USER aud1 IDENTIFIED BY aud10;
CREATE USER aud2 IDENTIFIED BY aud20;
CREATE USER aud3 IDENTIFIED BY aud30;
CREATE USER aud4 IDENTIFIED BY aud40;
CREATE USER coach1 IDENTIFIED BY coach10;
CREATE USER coach2 IDENTIFIED BY coach20;
CREATE USER coach3 IDENTIFIED BY coach30;
CREATE USER player1 IDENTIFIED BY P123;
CREATE USER player2 IDENTIFIED BY P123;
CREATE USER player3 IDENTIFIED BY P123;
CREATE USER player4 IDENTIFIED BY P123;
CREATE USER player5 IDENTIFIED BY P123;
CREATE USER player6 IDENTIFIED BY P123;
CREATE USER player7 IDENTIFIED BY P123;
CREATE USER player8 IDENTIFIED BY P123;
CREATE USER player9 IDENTIFIED BY P123;
CREATE USER player10 IDENTIFIED BY P123;
CREATE USER player11 IDENTIFIED BY P123;
CREATE USER player12 IDENTIFIED BY P123;
CREATE USER player13 IDENTIFIED BY P123;
CREATE USER player14 IDENTIFIED BY P123;
CREATE USER player15 IDENTIFIED BY P123;
CREATE USER player16 IDENTIFIED BY P123;
CREATE USER player17 IDENTIFIED BY P123;
CREATE USER player18 IDENTIFIED BY P123;
CREATE USER player19 IDENTIFIED BY P123;
CREATE USER player20 IDENTIFIED BY P123;

-- CREATE PUBLIC SYNONYMS
CREATE PUBLIC SYNONYM myuser FOR "USER"; 
CREATE PUBLIC SYNONYM aud FOR AUDIENCE; 
CREATE PUBLIC SYNONYM stats FOR PLAYERSTATS; 
CREATE PUBLIC SYNONYM coach FOR COACH;
CREATE PUBLIC SYNONYM matchofficial FOR MATCHOFFICIAL;
CREATE PUBLIC SYNONYM tournament FOR TOURNAMENT;
CREATE PUBLIC SYNONYM venue FOR VENUE;
CREATE PUBLIC SYNONYM team FOR TEAM;
CREATE PUBLIC SYNONYM match_tbl FOR MATCHES;
CREATE PUBLIC SYNONYM matchteam FOR MATCHTEAM;
CREATE PUBLIC SYNONYM player FOR PLAYER;
CREATE PUBLIC SYNONYM tournamentteam FOR TOURNAMENTTEAM;
CREATE PUBLIC SYNONYM score FOR SCORE;
CREATE PUBLIC SYNONYM tournamentvenue FOR TOURNAMENTVENUE;
CREATE PUBLIC SYNONYM ticket FOR TICKET;
CREATE PUBLIC SYNONYM schedulelog FOR SCHEDULELOG;


-- ADMIN: full access
GRANT SELECT, INSERT, UPDATE, DELETE ON "User" TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON AUDIENCE TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON COACH TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON MATCHOFFICIAL TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON TOURNAMENT TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON VENUE TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON TEAM TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON MATCHES TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON MATCHTEAM TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PLAYER TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PLAYERSTATS TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON SCORE TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON TOURNAMENTTEAM TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON TOURNAMENTVENUE TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON TICKET TO IFTIKHAR;
GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEDULELOG TO IFTIKHAR;

-- TOURNAMENT_MANAGER: select, insert, update (no delete on TOURNAMENT and TEAM)
GRANT SELECT, INSERT, UPDATE ON TOURNAMENT TO TALAT;
GRANT SELECT, INSERT, UPDATE ON VENUE TO TALAT;
GRANT SELECT, INSERT, UPDATE ON MATCHES TO TALAT;
GRANT SELECT, INSERT, UPDATE ON TEAM TO TALAT;
GRANT SELECT, INSERT, UPDATE ON MATCHTEAM TO TALAT;
GRANT SELECT, INSERT, UPDATE ON TOURNAMENTTEAM TO TALAT;
GRANT SELECT, INSERT, UPDATE ON SCORE TO TALAT;
GRANT SELECT, INSERT, UPDATE ON PLAYERSTATS TO TALAT;

-- TEAM_MANAGER: select tournaments, manage teams & players
GRANT SELECT ON TOURNAMENT TO MUBEEN;
GRANT SELECT, INSERT, UPDATE ON TEAM TO MUBEEN;
GRANT SELECT, INSERT, UPDATE, DELETE ON PLAYER TO MUBEEN;
GRANT SELECT ON MATCHES TO MUBEEN;
GRANT SELECT ON SCORE TO MUBEEN;

-- SCORER: read all, modify PlayerStats only
GRANT SELECT ON TOURNAMENT TO MARYAM;
GRANT SELECT ON VENUE TO MARYAM;
GRANT SELECT ON MATCHES TO MARYAM;
GRANT SELECT ON TEAM TO MARYAM;
GRANT SELECT ON MATCHTEAM TO MARYAM;
GRANT SELECT ON PLAYER TO MARYAM;
GRANT SELECT ON SCORE TO MARYAM;
GRANT SELECT, INSERT, UPDATE ON PLAYERSTATS TO MARYAM;

-- PLAYERS: read-only views + update own profile
GRANT SELECT ON TournamentScheduleView TO PLAYER1;
GRANT SELECT ON TeamRosterView TO PLAYER1;
GRANT SELECT ON PlayerPerformanceView TO PLAYER1;
GRANT SELECT ON MatchScoreView TO PLAYER1;
GRANT UPDATE (username, password, email) ON "User" TO PLAYER1;

-- Repeat for PLAYER2, PLAYER3, ..., PLAYER20
-- COACH: read-only views
GRANT SELECT ON TournamentScheduleView TO COACH1;
GRANT SELECT ON TeamRosterView TO COACH1;
GRANT SELECT ON PlayerPerformanceView TO COACH1;
GRANT SELECT ON MatchScoreView TO COACH1;

-- AUDIENCE: read-only views
GRANT SELECT ON AudienceBookingView TO AUD1;
GRANT SELECT ON TournamentScheduleView TO AUD1;
GRANT SELECT ON MatchScoreView TO AUD1;

-- Repeat for AUD2, AUD3, AUD4, AUD5

