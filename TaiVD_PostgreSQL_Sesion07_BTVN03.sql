create database seesion_07;

create schema btvn03;

set search_path to btvn03;

create table post
(
    post_id    serial primary key,
    user_id    int not null,
    content    text,
    tags       text[],
    created_at timestamp default current_timestamp,
    is_public  boolean   default true
);

create table post_like
(
    user_id  int not null,
    post_id  int not null,
    liked_at timestamp default current_timestamp,
    primary key (user_id, post_id)
);


insert into post (user_id, content, tags, created_at, is_public)
select (random() * 1000 + 1)::int,              -- random user_id từ 1 đến 1000
       case
           when i % 10 = 0 then 'bài viết này nói về chuyến đi du lịch cực kỳ thú vị số ' || i
           else 'đây là nội dung bài đăng ngẫu nhiên để test cơ sở dữ liệu số ' || i
           end,
       case
           when i % 4 = 0 then array ['travel', 'food']
           when i % 4 = 1 then array ['music', 'art']
           when i % 4 = 2 then array ['tech', 'travel']
           else array ['lifestyle']
           end,
       now() - (random() * interval '30 days'), -- thời gian đăng ngẫu nhiên trong 30 ngày đổ lại
       random() > 0.2                           -- 80% bài viết là public (true)
from generate_series(1, 100000) as i;

insert into post_like (user_id, post_id, liked_at)
select (i % 1000) + 1 as user_id,
       (i / 1000) + 1 as post_id,
       now() - (random() * interval '7 days')
from generate_series(1, 100000) as i;

--1. Tối ưu hóa truy vấn tìm kiếm bài đăng công khai theo từ khóa:
--a. Tạo Expression Index sử dụng LOWER(content) để tăng tốc tìm kiếm
-- 1. bật extension hỗ trợ tìm kiếm chuỗi (chỉ cần chạy 1 lần cho database)
create extension if not exists pg_trgm;
create index idx_post_content_trgm on post using gin (lower(content) gin_trgm_ops);

--b. So sánh hiệu suất trước và sau khi tạo chỉ mục
explain analyze
select *
from post
where lower(content) like '%du lịch%';

--2. Tối ưu hóa truy vấn lọc bài đăng theo thẻ (tags):
-- a. tạo gin index cho cột tags
create index idx_post_tags_gin on post using gin (tags);

-- b. phân tích hiệu suất bằng explain analyze
explain analyze
select *
from post
where tags @> array ['travel'];
-- Bài tập mở rộng yêu cầu cần tìm hiểu thêm kiến thức để làm được (có thể bỏ qua):
--3. Tối ưu hóa truy vấn tìm bài đăng mới trong 7 ngày gần nhất:
-- a. tạo partial index (giống y hệt đề bài cung cấp)
create index idx_post_recent_public
    on post (created_at desc)
    where is_public = true;

-- b. kiểm tra hiệu suất với truy vấn
explain analyze
select *
from post
where is_public = true
  and created_at >= now() - interval '7 days';

--4. Phân tích chỉ mục tổng hợp (Composite Index):
-- a. tạo chỉ mục tổng hợp
create index idx_post_user_created on post (user_id, created_at desc);

-- b. kiểm tra hiệu suất (ví dụ: lấy 10 bài đăng gần đây nhất của người bạn có user_id = 5)
explain analyze
select *
from post
where user_id = 5
order by created_at desc
limit 10;

select *
from post;
select *
from post_like;
