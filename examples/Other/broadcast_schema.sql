create table segment
(
	uuid varchar(40) not null,
	sessionToken varchar(100),
	startTime bigint,
	endTime bigint,
	outUrl varchar(255),
	outPath varchar(255),
	primary key (uuid)
);

create table speech
(
	segmentId varchar(40) not null,
	startTime bigint,
	duration bigint,
	text varchar(255),
	confidence double precision,
	constraint fk_speech_segment foreign key (segmentId) references segment(uuid)
);

create table ocr
(
	segmentId varchar(40) not null,
	startTime bigint,
	duration bigint,
	text varchar(255),
	confidence double precision,
	regionLeft integer,
	regionTop integer,
	regionWidth integer,
	regionHeight integer,
	constraint fk_ocr_segment foreign key (segmentId) references segment(uuid)
);