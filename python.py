import snowflake.snowpark.functions as F

def main(session):
    session.use_warehouse("FINAL_WH")
    session.use_database("BIGDATA_FINAL")
    session.use_schema("CRYPTO_APP")

    # 1. Read raw table
    df_raw = session.table("KAGGLE_RAW")

    # 2. Cleaning & preparation in Snowpark (no write)
    df_clean = (
        df_raw
        .filter(F.col("C1") != F.lit("show_id"))  # drop header row
        .with_column("SHOW_ID", F.col("C1"))
        .with_column("TYPE", F.col("C2"))
        .with_column("TITLE", F.col("C3"))
        .with_column("DIRECTOR", F.col("C4"))
        .with_column("CAST", F.col("C5"))
        .with_column("COUNTRY", F.col("C6"))
        .with_column("DATE_ADDED_RAW", F.col("C7"))
        .with_column("DATE_ADDED", F.to_date(F.col("C7"), "MMMM DD, YYYY"))
        .with_column(
            "RELEASE_YEAR",
            F.sql_expr("TRY_TO_NUMBER(C8)::INT")
        )
        .with_column("RATING", F.col("C9"))
        .with_column("DURATION", F.col("C10"))
        .with_column("LISTED_IN", F.col("C11"))
        .with_column("DESCRIPTION", F.col("C12"))
        .select(
            "SHOW_ID",
            "TYPE",
            "TITLE",
            "DIRECTOR",
            "CAST",
            "COUNTRY",
            "DATE_ADDED_RAW",
            "DATE_ADDED",
            "RELEASE_YEAR",
            "RATING",
            "DURATION",
            "LISTED_IN",
            "DESCRIPTION"
        )
    )

    # 3. Show cleaned preview (for screenshots)
    df_clean.show(5)

    # 4. Simple analysis: top countries
    stats = (
        df_clean
        .group_by("COUNTRY")
        .agg(F.count("*").alias("NUM_TITLES"))
        .sort(F.col("NUM_TITLES").desc())
        .limit(10)
    )
    stats.show()

    return "Snowpark cleaning + analysis executed (final table persisted via SQL)."
