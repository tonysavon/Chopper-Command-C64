// The camera follows a point ahead of the helicopter so there is room to aim.
camera:
{
	.const LEFT_LOOK = 320 - 72
	.const LOOK_STEP = 4

	chase:
				lda #CAMERA_RIGHT_LOOK
				ldx facing
				beq !target+
				lda #LEFT_LOOK
			!target:
				// Shift the look-ahead over several frames when the helicopter turns.
				cmp sub1 + 1
				beq !ok+
				
				bcs !mustincrease+
				
				lda sub1 + 1
				sec
				sbc #LOOK_STEP
				sta sub1 + 1
				jmp !ok+
				
			!mustincrease:	
				lda #LOOK_STEP
				clc
				adc sub1 + 1
				sta sub1 + 1
				
			!ok:				

				sec
				lda xpos + 1
		sub1:	sbc #CAMERA_RIGHT_LOOK
				sta p0tmp + 1
				lda xpos + 2
				sbc #0
				sta p0tmp + 2

			
				//p0tmp is the target.
				// Move a quarter of the remaining distance along the short path around the map.
			
				//compute the two distances. Left and right
					
				lda p0tmp + 1
				sec
				sbc camera_x + 1
				sta p0tmp + 3
				lda p0tmp + 2
				sbc camera_x + 2
				sta p0tmp + 4

		
				lda camera_x + 1
				sec
				sbc p0tmp + 1
				sta p0tmp + 5
				lda camera_x + 2
				sbc p0tmp + 2
				sta p0tmp + 6
				
			

				//where do we need to go?
				lda p0tmp + 4
				cmp p0tmp + 6
				bcs !left+
				
				//right
				lda p0tmp + 1
				sec
				sbc camera_x + 1
				sta p0tmp + 3
				lda p0tmp + 2
				sbc camera_x + 2
				sta p0tmp + 4
				
				lsr p0tmp + 4
				ror p0tmp + 3
				
				lsr p0tmp + 4
				ror p0tmp + 3
				
				lda p0tmp + 3
		
				clc
				adc camera_x + 1
				sta camera_x + 1
				lda camera_x + 2
				adc p0tmp + 4
				sta camera_x + 2
	
				jmp !next+
				
				
		!left:		
				
				lda camera_x + 1
				sec
				sbc p0tmp + 1
				sta p0tmp + 3
				lda camera_x + 2 
				sbc p0tmp + 2
				sta p0tmp + 4
				
				
		
				lsr p0tmp + 4
				ror p0tmp + 3	
			
				lsr p0tmp + 4
				ror p0tmp + 3	
				
			!skp:
				
				lda camera_x + 1
				sec
				sbc p0tmp + 3
				sta camera_x + 1
				lda camera_x + 2
				sbc p0tmp + 4
				sta camera_x + 2
	
				
				jmp !next+
										
		!next:	

				lda camera_x + 1
				and #7
				eor #7
				ora #$d0
				sta hwscroll
			
				lda camera_x + 1
				alr #7 * 2
				eor #7				
				ora #$d0
				sta clouds_hwscroll 
				
				lda camera_x + 1
				sec
				sbc #<[$0a00 / 2 - 160]
				sta radar.pixelviewport
				lda camera_x + 2
				sbc #>[$0a00 / 2 - 160]
				bpl !+
				clc
				adc #$0a
			!:
				sta radar.pixelviewport + 1	

					
				rts
									
}