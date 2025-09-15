
// === NEO4J IMPORT CYPHER QUERIES ===

// 1. Create Collections
LOAD CSV WITH HEADERS FROM 'file:///neo4j_collections.csv' AS row
CREATE (c:Collection {
    id: row.collection_id,
    name: row.collection_name,
    slug: row.collection_slug
});

// 2. Create Items
LOAD CSV WITH HEADERS FROM 'file:///neo4j_items.csv' AS row
CREATE (i:Item {
    id: row.item_id,
    zotero_key: row.zotero_key,
    type: row.item_type,
    title: row.title,
    url: row.url,
    domain: row.domain,
    abstract: row.abstract,
    note_text: row.note_text,
    has_url: toBoolean(row.has_url),
    has_abstract: toBoolean(row.has_abstract),
    has_note: toBoolean(row.has_note)
});

// 3. Create Content
LOAD CSV WITH HEADERS FROM 'file:///neo4j_content.csv' AS row
CREATE (c:Content {
    id: row.content_id,
    type: row.content_type,
    page_title: row.page_title,
    text: row.text_content,
    length: toInteger(row.text_length),
    word_count: toInteger(row.word_count),
    language: row.language,
    extracted_date: date(row.extracted_date)
});

// 4. Create Keywords
LOAD CSV WITH HEADERS FROM 'file:///neo4j_keywords.csv' AS row
MERGE (k:Keyword {id: row.keyword_id})
SET k.word = row.keyword,
    k.length = toInteger(row.keyword_length),
    k.category = row.category;

// 5. Create Relationships
LOAD CSV WITH HEADERS FROM 'file:///neo4j_relationships.csv' AS row
MATCH (source), (target)
WHERE (source:Item OR source:Content OR source:Collection) AND source.id = row.source_id
  AND (target:Item OR target:Content OR target:Collection OR target:Keyword) AND target.id = row.target_id
CALL apoc.create.relationship(source, row.relationship_type, {}, target) YIELD rel
RETURN count(rel);

// 6. Create Indexes for Performance
CREATE INDEX item_id_index IF NOT EXISTS FOR (i:Item) ON (i.id);
CREATE INDEX collection_id_index IF NOT EXISTS FOR (c:Collection) ON (c.id);
CREATE INDEX content_id_index IF NOT EXISTS FOR (c:Content) ON (c.id);
CREATE INDEX keyword_id_index IF NOT EXISTS FOR (k:Keyword) ON (k.id);
CREATE INDEX keyword_word_index IF NOT EXISTS FOR (k:Keyword) ON (k.word);
CREATE INDEX item_type_index IF NOT EXISTS FOR (i:Item) ON (i.type);
CREATE INDEX content_type_index IF NOT EXISTS FOR (c:Content) ON (c.type);

// === EXAMPLE QUERIES FOR ANALYSIS ===

// Find most common item types
MATCH (i:Item)
RETURN i.type as item_type, count(*) as count
ORDER BY count DESC;

// Find items with most content
MATCH (i:Item)-[:HAS_CONTENT]->(c:Content)
RETURN i.title, c.word_count
ORDER BY c.word_count DESC
LIMIT 10;

// Find most common keywords
MATCH (k:Keyword)<-[:CONTAINS_KEYWORD]-(c:Content)
RETURN k.word, count(*) as frequency
ORDER BY frequency DESC
LIMIT 20;

// Find collections with most items
MATCH (col:Collection)<-[:BELONGS_TO]-(i:Item)
RETURN col.name, count(i) as item_count
ORDER BY item_count DESC;
    