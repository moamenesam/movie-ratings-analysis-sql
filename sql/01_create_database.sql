/* ============================================================
   Movie Ratings Analysis (MovieLens)
   01 - Create the database and the tables
   Target: SQL Server 2016 or later (run in SSMS or Azure Data Studio)
   ============================================================ */

IF DB_ID('MovieLens') IS NULL
    CREATE DATABASE MovieLens;
GO

USE MovieLens;
GO

IF OBJECT_ID('dbo.ratings', 'U')      IS NOT NULL DROP TABLE dbo.ratings;
IF OBJECT_ID('dbo.movie_genres', 'U') IS NOT NULL DROP TABLE dbo.movie_genres;
IF OBJECT_ID('dbo.tags', 'U')         IS NOT NULL DROP TABLE dbo.tags;
IF OBJECT_ID('dbo.movies', 'U')       IS NOT NULL DROP TABLE dbo.movies;
GO

CREATE TABLE dbo.movies
(
    movie_id     INT NOT NULL PRIMARY KEY,
    title        VARCHAR(300) NOT NULL,
    release_year INT NULL,                 -- taken from the "(1995)" at the end of the title
    genres       VARCHAR(200) NOT NULL     -- pipe-separated, as delivered
);
GO

-- Genres split into one row per movie and genre, so they can be aggregated.
CREATE TABLE dbo.movie_genres
(
    movie_id INT NOT NULL,
    genre    VARCHAR(30) NOT NULL,
    CONSTRAINT pk_movie_genres PRIMARY KEY (movie_id, genre),
    CONSTRAINT fk_movie_genres_movies FOREIGN KEY (movie_id) REFERENCES dbo.movies (movie_id)
);
GO

CREATE TABLE dbo.ratings
(
    user_id    INT NOT NULL,
    movie_id   INT NOT NULL,
    rating     DECIMAL(2,1) NOT NULL,      -- 0.5 to 5.0 in half stars
    rated_date DATE NOT NULL,
    rated_year INT NOT NULL,
    CONSTRAINT fk_ratings_movies FOREIGN KEY (movie_id) REFERENCES dbo.movies (movie_id)
);
GO

CREATE TABLE dbo.tags
(
    user_id     INT NOT NULL,
    movie_id    INT NOT NULL,
    tag         VARCHAR(200) NOT NULL,
    tagged_date DATE NOT NULL,
    CONSTRAINT fk_tags_movies FOREIGN KEY (movie_id) REFERENCES dbo.movies (movie_id)
);
GO

SELECT 'movies' AS table_name, COUNT(*) AS rows FROM dbo.movies
UNION ALL SELECT 'movie_genres', COUNT(*) FROM dbo.movie_genres
UNION ALL SELECT 'ratings', COUNT(*) FROM dbo.ratings
UNION ALL SELECT 'tags', COUNT(*) FROM dbo.tags;
GO
