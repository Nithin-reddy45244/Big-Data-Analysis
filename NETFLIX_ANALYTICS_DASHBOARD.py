import streamlit as st
from snowflake.snowpark.context import get_active_session
import pandas as pd


session = get_active_session()

st.title("Netflix Streaming Dataset Dashboard")
st.write("Explore Netflix movies and TV shows using interactive filters below.")

df = session.table("KAGGLE_CLEAN").to_pandas()

st.sidebar.header("Filters")

selected_type = st.sidebar.selectbox(
    "Select Type:", 
    options=["All"] + sorted(df["TYPE"].dropna().unique().tolist())
)

selected_rating = st.sidebar.selectbox(
    "Select Rating:",
    options=["All"] + sorted(df["RATING"].dropna().unique().tolist())
)

selected_country = st.sidebar.selectbox(
    "Select Country:", 
    options=["All"] + sorted(df["COUNTRY"].dropna().unique().tolist())
)

min_year = int(df["RELEASE_YEAR"].min())
max_year = int(df["RELEASE_YEAR"].max())

year_range = st.sidebar.slider(
    "Select Release Year Range:",
    min_value=min_year,
    max_value=max_year,
    value=(min_year, max_year)
)


filtered_df = df.copy()

if selected_type != "All":
    filtered_df = filtered_df[filtered_df["TYPE"] == selected_type]

if selected_rating != "All":
    filtered_df = filtered_df[filtered_df["RATING"] == selected_rating]

if selected_country != "All":
    filtered_df = filtered_df[filtered_df["COUNTRY"] == selected_country]

filtered_df = filtered_df[
    (filtered_df["RELEASE_YEAR"] >= year_range[0]) &
    (filtered_df["RELEASE_YEAR"] <= year_range[1])
]


st.subheader("Summary Metrics")

col1, col2, col3 = st.columns(3)
col1.metric("Total Titles", len(filtered_df))
col2.metric("Movies", int((filtered_df["TYPE"] == "Movie").sum()))
col3.metric("TV Shows", int((filtered_df["TYPE"] == "TV Show").sum()))

st.divider()

st.subheader("Growth of Titles by Release Year")

year_counts = (
    filtered_df.groupby("RELEASE_YEAR")
    .size()
    .reset_index(name="COUNT")
    .sort_values("RELEASE_YEAR")
)

if not year_counts.empty:
    st.line_chart(year_counts, x="RELEASE_YEAR", y="COUNT")
else:
    st.info("No data available for the selected filters.")

st.subheader("Most Frequent Genres")

if "LISTED_IN" in filtered_df.columns:
    genres = (
        filtered_df["LISTED_IN"]
        .dropna()
        .str.split(",")
        .explode()
        .str.strip()
        .value_counts()
        .reset_index()
    )

    genres.columns = ["GENRE", "COUNT"]

    genres = genres.head(10)

    if not genres.empty:
        st.bar_chart(genres, x="GENRE", y="COUNT")
    else:
        st.info("No genre data available for this filter.")
else:
    st.error("LISTED_IN column not found.")

st.subheader("Preview Filtered Dataset")
st.dataframe(filtered_df.head(30), use_container_width=True)

